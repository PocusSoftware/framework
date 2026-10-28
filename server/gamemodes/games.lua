local config = require('shared.config')
local buckets = require('server.gamemodes.buckets')
local spawns = require('server.gamemodes.spawns')
local vehicles = require('server.gamemodes.vehicles')
local rewards = require('server.gamemodes.rewards')
local dbStats = require('server.database.stats')

---@class Game
---@field id integer
---@field mode GameMode
---@field bucket integer
---@field players string[]
---@field spawnIndex table<string, integer>
---@field round integer?
---@field roundToken integer?
---@field deathHandledForRound integer?
---@field pendingDeath { round: integer, victim: string, killer: string?, weapon: number? }?
local gameApi = {} -- luacheck: ignore 211 (only anchors the Game class annotation)

local nextGameId = 0
---@type table<integer, Game>
local games = {}
---@type table<string, Game>
local playerToGame = {}

---@param player unknown
---@return integer?
local function getFromPlayer(player)
    player = tostring(player)

    local game = playerToGame[player]
    return game?.id
end

---@return boolean
local function hasPlayersInGames()
    return next(playerToGame) ~= nil
end

---@param id integer
---@return string[]?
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

local DEATH_RESOLVE_DELAY <const> = 300

--- Counts the death in the mode's stats group, pays the kill reward, then lets the mode react.
---@param game Game
---@param victim string
---@param killer string?
---@param weapon number?
local function handleDeath(game, victim, killer, weapon)
    local mode = game.mode

    dbStats.AddPlayerDeath(victim, mode.group)
    if killer ~= nil and killer ~= victim then
        dbStats.AddPlayerKill(killer, mode.group)
        rewards.award(mode, killer, 'kill')
    end

    mode.events.playerDied(game.id, victim, killer, weapon)
end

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

---@param victim unknown
---@param killer unknown
---@param weapon number?
local function reportDeath(victim, killer, weapon)
    victim = tostring(victim)
    killer = killer and tostring(killer) or nil

    local game = playerToGame[victim]
    if game == nil then
        return
    end

    if game.round == nil then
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
---@param data VehicleSpawn
---@param owner unknown?
---@return integer?
local function spawnVehicle(id, data, owner)
    local game = games[id]
    if game == nil then
        return nil
    end

    owner = owner and tostring(owner) or nil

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
---@param player string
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
---@param player string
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

    spawnPlayer(game, tostring(player), loadoutOverride)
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

---@param id integer
function startRound(id)
    local game = games[id]
    if game == nil then
        return
    end

    game.round = (game.round or 0) + 1
    game.roundToken = (game.roundToken or 0) + 1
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

---@param id integer
function endRound(id)
    local game = games[id]
    if game == nil then
        return
    end

    game.mode.events.roundEnded(id, game.round)
    vehicles.deleteAll(id)
    sweepBucketObjects(game.bucket)

    if game.round >= game.mode.rounds.count then
        game.mode.events.matchEnded(id)
        return
    end

    startRound(id)
end

---@param gamemode GameMode
---@return integer
local function create(gamemode)
    nextGameId += 1

    local id = nextGameId
    games[id] = {
        id = id,
        mode = gamemode,
        bucket = buckets.getAvailable(),
        players = {},
        spawnIndex = {},
    }

    gamemode.events.gameStarted(id)

    if gamemode.rounds then
        startRound(id)
    else
        spawnModeVehicles(games[id])
    end

    return id
end

---@param id integer
---@param player unknown
---@return boolean
local function join(id, player)
    player = tostring(player)

    local game = games[id]
    if game == nil or #game.players >= game.mode.maxPlayers then
        print(('player %s could not join'):format(player))
        return false
    end

    print(('switching player %s bucket and making them join'):format(player))
    playerToGame[player] = game

    local index = #game.players + 1
    game.players[index] = player
    game.spawnIndex[player] = index

    SetPlayerRoutingBucket(player, game.bucket)
    game.mode.events.playerJoined(id, player)

    if game.mode.spawnPoints then
        spawnPlayer(game, player)
    end

    return true
end

---@param player unknown
local function leave(player)
    player = tostring(player)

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

    if #game.players == 0 then
        vehicles.deleteAll(game.id)
    end

    SetPlayerRoutingBucket(player, 0)
    game.mode.events.playerLeft(game.id, player)
    lib.emitClient(player, lib.CLIENT_EVENT.SPAWN, { coords = config.Safezone.coords })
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
    reportDeath = reportDeath,
}
