local config = require('shared.config')
local serverConfig = require('server.config')
local buckets = require('server.gamemodes.buckets')
local spawns = require('server.gamemodes.spawns')
local vehicles = require('server.gamemodes.vehicles')
local rewards = require('server.gamemodes.rewards')
local dbStats = require('server.database.stats')

---@alias GameState 'lobby' | 'running' | 'ended'

---@class Game
---@field id integer
---@field mode GameMode
---@field bucket integer
---@field state GameState
---@field players integer[]
---@field spawnIndex table<integer, integer>
---@field nextSpawnIndex integer
---@field round integer?
---@field roundToken integer
---@field deathHandledForRound integer?
---@field pendingDeath { round: integer, victim: integer, killer: integer?, weapon: number? }?
local gameApi = {} -- luacheck: ignore 211 (only anchors the Game class annotation)

---@class GameResult
---@field winners integer[]? Paid the mode's `win` reward.
---@field notify (NotifyOptions | fun(player: integer): NotifyOptions?)? Sent to every player still in the game.

local LOBBY_COUNTDOWN <const> = serverConfig.Gamemodes.lobbyCountdown

local nextGameId = 0
---@type table<integer, Game>
local games = {}
---@type table<integer, Game>
local playerToGame = {}

--- Player ids are integers in the gamemode layer, whatever the caller passes.
---@param player unknown
---@return integer
local function toPlayer(player)
    return math.tointeger(tonumber(player)) --[[@as integer]]
end

---@param player unknown
---@return integer?
local function getFromPlayer(player)
    local game = playerToGame[toPlayer(player)]
    return game?.id
end

---@return boolean
local function hasPlayersInGames()
    return next(playerToGame) ~= nil
end

---@param id integer
---@return integer[]?
local function getPlayers(id)
    local game = games[id]
    return game?.players
end

---@param id integer
---@return GameMode?
local function getMode(id)
    local game = games[id]
    return game?.mode
end

---@param id integer
---@param data VehicleSpawn
---@param owner unknown?
---@return integer?
local function spawnVehicle(id, data, owner)
    local game = games[id]
    if game == nil then
        return nil
    end

    owner = owner and toPlayer(owner) or nil

    local vehicle = vehicles.spawn(game, data, owner)
    if vehicle ~= nil then
        game.mode.events.vehicleSpawned(id, vehicle, owner)
    end

    return vehicle
end

---@param id integer
---@return integer[]
local function getVehicles(id)
    return vehicles.getAll(id)
end

---@param id integer
---@param vehicle integer
local function deleteVehicle(id, vehicle)
    vehicles.delete(id, vehicle)
end

---@param game Game
local function spawnModeVehicles(game)
    local list = game.mode.vehicles
    if list == nil then
        return
    end

    for i = 1, #list do
        spawnVehicle(game.id, list[i])
    end
end

---@param game Game
---@param player integer
---@param coords vector4
---@return integer? netId
local function spawnPlayerVehicle(game, player, coords)
    local vehicleConfig = game.mode.playerVehicle
    if vehicleConfig == nil then
        return nil
    end

    vehicles.deleteOwned(game.id, player)

    local vehicle = spawnVehicle(game.id, {
        model = vehicleConfig.model,
        type = vehicleConfig.type,
        plate = vehicleConfig.plate,
        coords = coords,
    }, player)

    return vehicle and NetworkGetNetworkIdFromEntity(vehicle) or nil
end

---@param game Game
---@param player integer
---@param loadoutOverride string[]?
local function spawnPlayer(game, player, loadoutOverride)
    local coords = spawns.resolve(game.mode.spawnPoints, game.spawnIndex[player])
    if coords ~= nil then
        local vehicle = spawnPlayerVehicle(game, player, coords)
        lib.emitClient(player, lib.CLIENT_EVENT.SPAWN, {
            coords = coords,
            loadout = loadoutOverride or game.mode.loadout,
            showCountdown = game.mode.rounds ~= nil,
            noCrits = game.mode.noCrits,
            vehicle = vehicle,
        })
    end
end

---@param id integer
---@param player unknown
---@param loadoutOverride string[]?
local function respawn(id, player, loadoutOverride)
    local game = games[id]
    if game == nil then
        return
    end

    spawnPlayer(game, toPlayer(player), loadoutOverride)
end

---@param bucket integer
local function sweepBucketObjects(bucket)
    local objects = GetAllObjects()
    for i = 1, #objects do
        local obj = objects[i]
        if GetEntityRoutingBucket(obj) == bucket then
            DeleteEntity(obj)
        end
    end
end

local startRound
local endRound
local endGame

--- Counts the death in the mode's stats group, pays the kill reward, lets the mode react,
--- then applies the mode's `onDeath`.
---@param game Game
---@param victim integer
---@param killer integer?
---@param weapon number?
local function handleDeath(game, victim, killer, weapon)
    local mode = game.mode

    dbStats.AddPlayerDeath(victim, mode.group)
    if killer ~= nil and killer ~= victim then
        dbStats.AddPlayerKill(killer, mode.group)
        rewards.award(mode, killer, 'kill')
    end

    mode.events.playerDied(game.id, victim, killer, weapon)

    -- The mode may have ended the game or removed the victim.
    if games[game.id] ~= game or playerToGame[victim] ~= game then
        return
    end

    local onDeath = mode.onDeath
    if onDeath == 'none' then
        return
    end

    if onDeath == 'respawn' or game.state == 'lobby' then
        spawnPlayer(game, victim)
    elseif onDeath == 'endRound' then
        endRound(game.id)
    end
end

local DEATH_RESOLVE_DELAY <const> = 300

---@param id integer
local function resolveDeath(id)
    local game = games[id]
    local pending = game?.pendingDeath
    if game == nil or pending == nil then
        return
    end

    game.pendingDeath = nil
    game.deathHandledForRound = pending.round

    handleDeath(game, pending.victim, pending.killer, pending.weapon)
end

--- Deaths that end the round are collected for a moment, so the killer of the first death
--- wins even when both players die, and only one death per round counts.
---@param victim unknown
---@param killer unknown
---@param weapon number?
local function reportDeath(victim, killer, weapon)
    victim = toPlayer(victim)
    killer = killer and toPlayer(killer) or nil

    local game = playerToGame[victim]
    if game == nil or game.state == 'ended' then
        return
    end

    if game.round == nil or game.mode.onDeath ~= 'endRound' then
        handleDeath(game, victim, killer, weapon)
        return
    end

    if game.deathHandledForRound == game.round then
        return
    end

    local pending = game.pendingDeath
    if pending ~= nil and pending.round == game.round then
        if killer ~= nil then
            pending.killer = killer
            pending.weapon = weapon
        end
        return
    end

    game.pendingDeath = { round = game.round, victim = victim, killer = killer, weapon = weapon }

    SetTimeout(DEATH_RESOLVE_DELAY, function()
        resolveDeath(game.id)
    end)
end

---@param id integer
function startRound(id)
    local game = games[id]
    if game == nil or game.state ~= 'running' then
        return
    end

    game.round = (game.round or 0) + 1
    game.roundToken += 1
    game.deathHandledForRound = nil
    game.pendingDeath = nil
    local token = game.roundToken

    spawnModeVehicles(game)

    for i = 1, #game.players do
        spawnPlayer(game, game.players[i])
    end

    game.mode.events.roundStarted(id, game.round)

    SetTimeout(game.mode.rounds.duration, function()
        local currentGame = games[id]
        if currentGame == nil or currentGame.roundToken ~= token then
            return
        end
        endRound(id)
    end)
end

--- Ends the current round and starts the next one. After the last round the mode gets
--- `matchEnded` to call `endGame` with its result, and the game ends without one otherwise.
---@param id integer
function endRound(id)
    local game = games[id]
    if game == nil or game.state ~= 'running' or game.round == nil then
        return
    end

    game.roundToken += 1
    game.mode.events.roundEnded(id, game.round)
    vehicles.deleteAll(id)
    sweepBucketObjects(game.bucket)

    if game.round >= game.mode.rounds.count then
        game.mode.events.matchEnded(id)
        endGame(id)
        return
    end

    startRound(id)
end

--- Removes the game and everything it spawned. Players must have left already.
---@param game Game
---@param result GameResult?
local function destroy(game, result)
    local id = game.id
    if games[id] ~= game then
        return
    end

    game.state = 'ended'
    game.roundToken += 1
    games[id] = nil

    local gameIds = game.mode.gameIds
    for i = 1, #gameIds do
        if gameIds[i] == id then
            table.remove(gameIds, i)
            break
        end
    end

    vehicles.deleteAll(id)
    sweepBucketObjects(game.bucket)

    game.mode.events.gameEnded(id, result)
end

---@param game Game
---@param player integer
local function addPlayer(game, player)
    playerToGame[player] = game

    game.players[#game.players + 1] = player
    game.nextSpawnIndex += 1
    game.spawnIndex[player] = game.nextSpawnIndex

    SetPlayerRoutingBucket(player, game.bucket)
    game.mode.events.playerJoined(game.id, player)

    -- Round modes spawn everyone when the round starts.
    local state = game.state
    if state == 'running' and game.round == nil or state == 'lobby' and game.mode.lobby then
        spawnPlayer(game, player)
    end
end

---@param player unknown
local function leave(player)
    player = toPlayer(player)

    local game = playerToGame[player]
    if game == nil then
        return
    end

    playerToGame[player] = nil
    game.spawnIndex[player] = nil
    vehicles.deleteOwned(game.id, player)

    for i = 1, #game.players do
        if game.players[i] == player then
            table.remove(game.players, i)
            break
        end
    end

    SetPlayerRoutingBucket(player, 0)
    game.mode.events.playerLeft(game.id, player)
    lib.emitClient(player, lib.CLIENT_EVENT.SPAWN, { coords = config.Safezone.coords })

    if #game.players == 0 and game.state ~= 'ended' then
        destroy(game)
    end
end

--- Ends the game: pays the winners, notifies and removes every player, then destroys it.
--- Safe to call again while it is ending, e.g. from `playerLeft`.
---@param id integer
---@param result GameResult?
function endGame(id, result)
    local game = games[id]
    if game == nil or game.state == 'ended' then
        return
    end

    game.state = 'ended'
    game.roundToken += 1

    local winners = result?.winners
    if winners ~= nil then
        for i = 1, #winners do
            rewards.award(game.mode, winners[i], 'win')
        end
    end

    local notify = result?.notify
    local players = {}
    for i = 1, #game.players do
        players[i] = game.players[i]
    end

    for i = 1, #players do
        local player = players[i]
        local options = type(notify) == 'function' and notify(player) or notify
        if options then
            lib.notify(player, options --[[@as NotifyOptions]])
        end
        leave(player)
    end

    destroy(game, result)
end

---@param id integer
local function begin(id)
    local game = games[id]
    if game == nil or game.state ~= 'lobby' then
        return
    end

    game.state = 'running'
    game.mode.events.gameStarted(id)

    if game.mode.rounds then
        startRound(id)
        return
    end

    spawnModeVehicles(game)
    for i = 1, #game.players do
        spawnPlayer(game, game.players[i])
    end
end

--- Creates a game with its first players. With `lobby` set on the mode, it waits for the
--- lobby countdown before it starts, otherwise it starts right away.
---@param gamemode GameMode
---@param players unknown[]
---@return integer
local function create(gamemode, players)
    nextGameId += 1

    local id = nextGameId
    local game = {
        id = id,
        mode = gamemode,
        bucket = buckets.getAvailable(),
        state = 'lobby',
        players = {},
        spawnIndex = {},
        nextSpawnIndex = 0,
        roundToken = 0,
    }
    games[id] = game
    gamemode.gameIds[#gamemode.gameIds + 1] = id

    gamemode.events.gameCreated(id)

    for i = 1, #players do
        addPlayer(game, toPlayer(players[i]))
    end

    if not gamemode.lobby then
        begin(id)
        return id
    end

    for i = 1, #game.players do
        lib.notify(game.players[i], {
            title = gamemode.label,
            description = lib.locale('gamemodes.lobby_countdown', LOBBY_COUNTDOWN),
            type = 'info',
        })
    end

    SetTimeout(LOBBY_COUNTDOWN * 1000, function()
        if games[id] == game then
            begin(id)
        end
    end)

    return id
end

---@param game Game
---@return boolean
local function canJoin(game)
    local mode = game.mode
    if game.state == 'ended' or #game.players >= mode.maxPlayers then
        return false
    end

    if mode.joinPolicy == 'open' then
        return true
    end

    return mode.joinPolicy == 'lobby' and game.state == 'lobby'
end

--- Joins a running game, following the mode's `joinPolicy`.
---@param id integer
---@param player unknown
---@return boolean
local function join(id, player)
    player = toPlayer(player)

    local game = games[id]
    if game == nil or player == nil or playerToGame[player] ~= nil or not canJoin(game) then
        return false
    end

    addPlayer(game, player)
    return true
end

return {
    spawnVehicle = spawnVehicle,
    getVehicles = getVehicles,
    deleteVehicle = deleteVehicle,
    getFromPlayer = getFromPlayer,
    hasPlayersInGames = hasPlayersInGames,
    getPlayers = getPlayers,
    getMode = getMode,
    create = create,
    join = join,
    leave = leave,
    respawn = respawn,
    endRound = endRound,
    endGame = endGame,
    reportDeath = reportDeath,
}
