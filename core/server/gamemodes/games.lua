local config = require('core.shared.config')
local serverConfig = require('core.server.config')
local buckets = require('core.server.gamemodes.buckets')
local spawns = require('core.server.gamemodes.spawns')
local vehicles = require('core.server.gamemodes.vehicles')
local dbModeData = require('core.server.database.modedata')

---@alias GameState 'lobby' | 'running' | 'ended'

---@class GameTeam
---@field id string
---@field label string
---@field spawnPoints SpawnPoints?
---@field players integer[]
---@field score integer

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
---@field teams table<string, GameTeam>? nil for modes without `teams`
---@field playerTeam table<integer, string>
---@field roles table<integer, string>
---@field deathCredit table<integer, integer> victim -> killer for the victim's next death
---@field kills table<integer, integer>
---@field deaths table<integer, integer>
---@field earned table<integer, { xp: integer, money: integer }> rewards paid in this game, shown at the end
---@field lobbyEndsAt integer game timer when the lobby countdown ends
---@field roundEndsAt integer? game timer when the current round runs out
---@field data table<string, any> mode state synced to every player, see `setState`
---@field zones CColshape[] removed with the game
---@field spawnedOnStart table<integer, boolean>? players `gameStarted` spawned itself, only while it runs
local gameApi = {} -- luacheck: ignore 211 (only anchors the Game class annotation)

---@class GameResult
---@field winners integer[]? Paid the mode's `win` reward. With winners or `draw`, every player gets the end screen.
---@field draw boolean? Nobody won, the end screen shows a draw.
---@field positions table<integer, integer>? Placement per player for the end screen, see `positionsFrom`.
---@field notify (NotifyOptions | fun(player: integer): NotifyOptions?)? Sent to every player still in the game.

---@class CreateOptions
---@field teams table<integer, string>? Team id per player, the rest are balanced.

local LOBBY_COUNTDOWN <const> = serverConfig.Gamemodes.lobbyCountdown
local RESULT_DURATION <const> = serverConfig.Gamemodes.resultDuration * 1000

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
---@return integer?
local function getBucket(id)
    local game = games[id]
    return game?.bucket
end

---@param id integer
---@return GameMode?
local function getMode(id)
    local game = games[id]
    return game?.mode
end

---@param list integer[]
---@param value integer
---@return integer?
local function indexOf(list, value)
    for i = 1, #list do
        if list[i] == value then
            return i
        end
    end
end

---@param list integer[]
---@param value integer
local function removeValue(list, value)
    local index = indexOf(list, value)
    if index then
        table.remove(list, index)
    end
end

--- Announces a reward due and remembers what was paid for the end screen.
---@param game Game
---@param player integer
---@param kind 'kill' | 'win'
local function pay(game, player, kind)
    local earned = game.earned[player]
    if earned == nil then
        earned = { xp = 0, money = 0 }
        game.earned[player] = earned
    end
    -- Whatever pays rewards (the economy addon) adds what it paid to `earned`.
    lib.hook.emit('game:reward', game.id, game.mode, player, kind, earned)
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
    if type(vehicleConfig) == 'function' then
        vehicleConfig = vehicleConfig(game.id, player)
    end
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

--- The weapons a player spawns with: the mode's list or its per player answer.
---@param game Game
---@param player integer
---@return string[]?
local function resolveLoadout(game, player)
    local loadout = game.mode.loadout
    if type(loadout) == 'function' then
        return loadout(game.id, player)
    end
    return loadout
end

---@param game Game
---@param player integer
local function spawnPlayer(game, player)
    local teamId = game.playerTeam[player]
    local team = teamId and game.teams?[teamId]

    local coords
    if team then
        coords = spawns.resolve(team.spawnPoints or game.mode.spawnPoints, indexOf(team.players, player) or 1)
    else
        coords = spawns.resolve(game.mode.spawnPoints, game.spawnIndex[player])
    end

    if coords == nil then
        return
    end

    if game.spawnedOnStart then
        game.spawnedOnStart[player] = true
    end

    local options = game.mode.spawnOptions and game.mode.spawnOptions(game.id, player) or {}
    local vehicle = spawnPlayerVehicle(game, player, coords)
    lib.emitClient(player, lib.CLIENT_EVENT.SPAWN, {
        coords = coords,
        loadout = options.loadout or resolveLoadout(game, player),
        showCountdown = game.mode.countdown,
        noCrits = game.mode.noCrits,
        vehicle = vehicle,
        model = options.model,
        health = options.health,
        armour = options.armour,
        invincible = options.invincible or game.mode.noDamage,
        frozen = options.frozen,
    })
end

---@param id integer
---@param player unknown
local function respawn(id, player)
    local game = games[id]
    if game == nil then
        return
    end

    spawnPlayer(game, toPlayer(player))
end

--- Swaps a player's car for the mode's current `playerVehicle` where the old one stands and
--- seats them in it, without a respawn.
---@param id integer
---@param player unknown
local function replaceVehicle(id, player)
    local game = games[id]
    if game == nil then
        return
    end

    player = toPlayer(player)
    local old = vehicles.getOwned(id, player)
    if old == nil then
        return
    end

    local coords = GetEntityCoords(old)
    local vehicle = spawnPlayerVehicle(game, player, vec4(coords.x, coords.y, coords.z, GetEntityHeading(old)))
    if vehicle then
        lib.emitClient(player, lib.CLIENT_EVENT.VEHICLE_REPLACED, { vehicle = vehicle })
    end
end

--- Replaces a player's weapons right away, e.g. a gun game upgrade.
---@param player unknown
---@param loadout string[]
local function setLoadout(player, loadout)
    lib.emitClient(toPlayer(player), lib.CLIENT_EVENT.LOADOUT_SET, { loadout = loadout })
end

--- The game as one player sees it. Roles stay out, they are private.
---@param game Game
---@param player integer
---@return table
local function statePayload(game, player)
    local teams
    if game.teams then
        teams = {}
        for id, team in pairs(game.teams) do
            local teamConfig
            for _, candidate in ipairs(game.mode.teams or {}) do
                if candidate.id == id then teamConfig = candidate end
            end
            teams[id] = { label = team.label, score = team.score, colour = teamConfig and teamConfig.hudColour, players = team.players }
        end
    end

    return {
        mode = game.mode.id,
        label = game.mode.label,
        state = game.state,
        round = game.round,
        rounds = game.mode.rounds and game.mode.rounds.count,
        timeLeft = game.roundEndsAt and math.max(game.roundEndsAt - GetGameTimer(), 0) or nil,
        team = game.playerTeam[player],
        teams = teams,
        scoreLimit = game.mode.scoreLimit,
        hud = game.mode.hud,
        firstPerson = game.mode.firstPerson,
        data = game.data,
        group = game.mode.group,
        noWeaponDamage = game.mode.noWeaponDamage,
        damageMultiplier = game.mode.damageMultiplier,
        friendlyFire = game.mode.friendlyFire,
        options = game.mode.options,
    }
end

--- Sends the game state to every player of the game.
---@param game Game
local function syncState(game)
    for i = 1, #game.players do
        local player = game.players[i]
        lib.emitClient(player, lib.CLIENT_EVENT.GAME_STATE, statePayload(game, player))
    end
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

---@param mode GameMode
---@return table<string, GameTeam>?
local function createTeams(mode)
    local configs = mode.teams
    if configs == nil then
        return nil
    end

    local teams = {}
    for i = 1, #configs do
        local teamConfig = configs[i]
        teams[teamConfig.id] = {
            id = teamConfig.id,
            label = teamConfig.label,
            spawnPoints = teamConfig.spawnPoints,
            players = {},
            score = 0,
        }
    end
    return teams
end

--- A team with the fewest players, picked at random when several are tied.
---@param game Game
---@return string
local function smallestTeam(game)
    local configs = game.mode.teams --[[@as TeamConfig[] ]]
    local teams = game.teams --[[@as table<string, GameTeam>]]
    local tied = {}
    local fewest
    for i = 1, #configs do
        local id = configs[i].id
        local count = #teams[id].players
        if fewest == nil or count < fewest then
            fewest = count
            tied = { id }
        elseif count == fewest then
            tied[#tied + 1] = id
        end
    end
    -- Random so the first player to join is not always on the same team.
    return tied[math.random(#tied)]
end

---@param game Game
---@param player integer
---@param teamId string?
local function assignTeam(game, player, teamId)
    local teams = game.teams --[[@as table<string, GameTeam>]]
    local current = game.playerTeam[player]
    if current ~= nil then
        removeValue(teams[current].players, player)
    end

    local team = teamId and teams[teamId]
    if not team then
        game.playerTeam[player] = nil
    else
        team.players[#team.players + 1] = player
        game.playerTeam[player] = team.id
    end

    syncState(game)
end

--- Highest score among the teams other than `teamId`.
---@param game Game
---@param teamId string
---@return integer
local function bestOtherScore(game, teamId)
    local best = 0
    for id, team in pairs(game.teams or {}) do
        if id ~= teamId and team.score > best then
            best = team.score
        end
    end
    return best
end

--- Adds to a team's score. Reaching the mode's `scoreLimit` ends the game with that team as winners.
---@param game Game
---@param teamId string
---@param amount integer
local function scoreTeam(game, teamId, amount)
    local team = game.teams and game.teams[teamId]
    if team == nil or game.state ~= 'running' then
        return
    end

    team.score += amount
    syncState(game)
    game.mode.events.teamScored(game.id, teamId, team.score)

    local scoreLimit = game.mode.scoreLimit
    if scoreLimit == nil or team.score < scoreLimit or games[game.id] ~= game then
        return
    end

    local winnerScore, loserScore = team.score, bestOtherScore(game, teamId)
    local winners = table.move(team.players, 1, #team.players, 1, {})

    endGame(game.id, {
        winners = winners,
        notify = function(player)
            if game.playerTeam[player] == teamId then
                return { title = lib.locale('gamemodes.team_won_title'), description = lib.locale('gamemodes.team_won', winnerScore, loserScore), type = 'success' }
            end
            return { title = lib.locale('gamemodes.team_lost_title'), description = lib.locale('gamemodes.team_lost', team.label, winnerScore, loserScore), type = 'error' }
        end,
    })
end

--- Announces the death (stats), pays the kill reward, lets the mode react,
--- then applies the mode's `onDeath`.
---@param game Game
---@param victim integer
---@param killer integer?
---@param weapon number?
local function handleDeath(game, victim, killer, weapon)
    local mode = game.mode
    local killerTeam = killer and game.playerTeam[killer]
    -- Teammate kills, possible with friendly fire or explosions, never count as kills.
    local enemyKill = killer ~= nil and killer ~= victim and (killerTeam == nil or killerTeam ~= game.playerTeam[victim])

    lib.hook.emit('game:death', game.id, mode, victim, enemyKill and killer or nil)
    game.deaths[victim] = (game.deaths[victim] or 0) + 1
    if killer ~= nil and enemyKill then
        game.kills[killer] = (game.kills[killer] or 0) + 1
        pay(game, killer, 'kill')
        lib.emitClient(killer, lib.CLIENT_EVENT.KILL_CONFIRMED, { victim = GetPlayerName(tostring(victim)) or tostring(victim) })
    end

    mode.events.playerDied(game.id, victim, killer, weapon)

    -- The mode may have ended the game or removed the victim. An ended game keeps everyone
    -- where they are for the end screen, nobody respawns.
    if games[game.id] ~= game or game.state == 'ended' or playerToGame[victim] ~= game then
        return
    end

    if enemyKill and killerTeam ~= nil then
        scoreTeam(game, killerTeam, 1)
        if games[game.id] ~= game or game.state == 'ended' then
            return
        end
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

    local credited = game.deathCredit[victim]
    if credited ~= nil then
        game.deathCredit[victim] = nil
        if killer == nil and playerToGame[credited] == game then
            killer = credited
        end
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

    local duration = game.mode.rounds.duration
    game.roundEndsAt = duration > 0 and GetGameTimer() + duration or nil
    syncState(game)
    spawnModeVehicles(game)

    for i = 1, #game.players do
        local player = game.players[i]
        lib.emitClient(player, lib.CLIENT_EVENT.GAME_ROUND, { round = game.round, rounds = game.mode.rounds.count })
        spawnPlayer(game, player)
    end

    game.mode.events.roundStarted(id, game.round)

    if duration > 0 then
        SetTimeout(duration, function()
            local currentGame = games[id]
            if currentGame == nil or currentGame.roundToken ~= token then
                return
            end
            endRound(id)
        end)
    end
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
    game.roundEndsAt = nil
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
    for i = 1, #game.zones do
        game.zones[i]:remove()
    end

    game.mode.events.gameEnded(id, result)
end

---@param game Game
---@param player integer
---@param teamId string?
local function addPlayer(game, player, teamId)
    playerToGame[player] = game

    game.players[#game.players + 1] = player
    game.nextSpawnIndex += 1
    game.spawnIndex[player] = game.nextSpawnIndex

    local teams = game.teams
    if teams then
        assignTeam(game, player, teamId and teams[teamId] and teamId or smallestTeam(game))
    end

    SetPlayerRoutingBucket(tostring(player), game.bucket)
    if teams == nil then
        syncState(game)
    end
    game.mode.events.playerJoined(game.id, player)

    if game.state == 'lobby' and game.mode.lobby then
        lib.emitClient(player, lib.CLIENT_EVENT.GAME_LOBBY, {
            label = game.mode.label,
            timeLeft = math.max(game.lobbyEndsAt - GetGameTimer(), 0),
        })
    end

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
    removeValue(game.players, player)

    if game.playerTeam[player] ~= nil then
        removeValue(game.teams[game.playerTeam[player]].players, player)
        game.playerTeam[player] = nil
    end
    syncState(game)

    game.deathCredit[player] = nil

    if game.roles[player] ~= nil then
        game.roles[player] = nil
        lib.emitClient(player, lib.CLIENT_EVENT.GAME_ROLE_ASSIGNED, {})
    end

    SetPlayerRoutingBucket(tostring(player), 0)
    game.mode.events.playerLeft(game.id, player)
    lib.emitClient(player, lib.CLIENT_EVENT.GAME_STATE, {})
    lib.emitClient(player, lib.CLIENT_EVENT.GAME_LOBBY, {})
    lib.emitClient(player, lib.CLIENT_EVENT.SPAWN, { coords = config.Lobby.coords })

    if #game.players == 0 and game.state ~= 'ended' and not game.mode.persistent then
        destroy(game)
    end
end

---@param game Game
---@param player integer
---@param result GameResult
---@param winners table<integer, boolean>
local function sendResult(game, player, result, winners)
    local earned = game.earned[player]
    local outcome = result.draw and 'draw' or (winners[player] and 'won' or 'lost')
    lib.emitClient(player, lib.CLIENT_EVENT.GAME_RESULT, {
        outcome = outcome,
        label = game.mode.label,
        xp = earned and earned.xp or 0,
        money = earned and earned.money or 0,
        position = result.positions and result.positions[player],
    })
end

--- Ends the game: pays the winners, notifies every player and shows them the end screen, then
--- removes them and destroys it. Games that end without winners or a draw (someone left) skip
--- the end screen. Safe to call again while it is ending, e.g. from `playerLeft`.
---@param id integer
---@param result GameResult?
function endGame(id, result)
    local game = games[id]
    if game == nil or game.state == 'ended' then
        return
    end

    game.state = 'ended'
    game.roundToken += 1
    game.roundEndsAt = nil
    syncState(game)

    local winners = {}
    for _, winner in ipairs(result?.winners or {}) do
        winners[winner] = true
        pay(game, winner, 'win')
    end

    local celebrate = result ~= nil and (result.winners ~= nil or result.draw == true)
    local notify = result?.notify
    local players = table.move(game.players, 1, #game.players, 1, {})

    for i = 1, #players do
        local player = players[i]
        local options = type(notify) == 'function' and notify(player) or notify
        if options then
            lib.notify(player, options --[[@as NotifyOptions]])
        end
        if celebrate then
            sendResult(game, player, result --[[@as GameResult]], winners)
        end
    end

    local function finish()
        for i = 1, #players do
            if playerToGame[players[i]] == game then
                leave(players[i])
            end
        end
        destroy(game, result)
    end

    if not celebrate then
        finish()
        return
    end

    -- Everyone stays where they are while the end screen plays, like at the end of a job.
    SetTimeout(RESULT_DURATION, finish)
end

--- Placements from scores, the highest first. Players with the same score share a place.
---@param scores table<integer, number>
---@return table<integer, integer>
local function positionsFrom(scores)
    local order = {}
    for player in pairs(scores) do
        order[#order + 1] = player
    end
    table.sort(order, function(a, b) return scores[a] > scores[b] end)

    local positions = {}
    for i = 1, #order do
        local player = order[i]
        local previous = order[i - 1]
        positions[player] = previous and scores[previous] == scores[player] and positions[previous] or i
    end
    return positions
end

---@param id integer
local function begin(id)
    local game = games[id]
    if game == nil or game.state ~= 'lobby' then
        return
    end

    game.state = 'running'
    syncState(game)
    if game.mode.lobby then
        for i = 1, #game.players do
            lib.emitClient(game.players[i], lib.CLIENT_EVENT.GAME_LOBBY, {})
        end
    end
    -- A mode can spawn its players itself on start, e.g. a kickoff. A second spawn right after
    -- would replace their car while the client still runs the first one.
    game.spawnedOnStart = {}
    game.mode.events.gameStarted(id)
    local spawnedOnStart = game.spawnedOnStart --[[@as table<integer, boolean>]]
    game.spawnedOnStart = nil

    if game.mode.rounds then
        startRound(id)
        return
    end

    spawnModeVehicles(game)
    for i = 1, #game.players do
        local player = game.players[i]
        if not spawnedOnStart[player] then
            spawnPlayer(game, player)
        end
    end
end

--- Creates a game with its first players. With `lobby` set on the mode, it waits for the
--- lobby countdown before it starts, otherwise it starts right away.
---@param gamemode GameMode
---@param players unknown[]
---@param options CreateOptions?
---@return integer
local function create(gamemode, players, options)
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
        teams = createTeams(gamemode),
        playerTeam = {},
        roles = {},
        deathCredit = {},
        kills = {},
        deaths = {},
        earned = {},
        data = {},
        zones = {},
        lobbyEndsAt = GetGameTimer() + LOBBY_COUNTDOWN * 1000,
    }
    games[id] = game
    gamemode.gameIds[#gamemode.gameIds + 1] = id

    gamemode.events.gameCreated(id)

    local teamOf = options?.teams or {}
    for i = 1, #players do
        local player = toPlayer(players[i])
        addPlayer(game, player, teamOf[player])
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

---@param player unknown
---@return string? teamId
local function getTeam(player)
    player = toPlayer(player)
    local game = playerToGame[player]
    return game and game.playerTeam[player]
end

--- Moves a player to another team of their game.
---@param player unknown
---@param teamId string
---@return boolean
local function setTeam(player, teamId)
    player = toPlayer(player)
    local game = playerToGame[player]
    if game == nil or game.teams == nil or game.teams[teamId] == nil then
        return false
    end

    assignTeam(game, player, teamId)
    return true
end

---@param id integer
---@param teamId string
---@return integer[]?
local function getTeamPlayers(id, teamId)
    local team = games[id]?.teams?[teamId]
    return team?.players
end

---@param id integer
---@param teamId string
---@return integer?
local function getTeamScore(id, teamId)
    local team = games[id]?.teams?[teamId]
    return team?.score
end

---@param id integer
---@param teamId string
---@param amount integer
local function addTeamScore(id, teamId, amount)
    local game = games[id]
    if game ~= nil then
        scoreTeam(game, teamId, amount)
    end
end

--- Gives a player a hidden role. Only the player is told, plus the players in `revealTo`
--- (e.g. traitors seeing each other).
---@param player unknown
---@param role string? nil clears it
---@param revealTo integer[]?
---@return boolean
local function setRole(player, role, revealTo)
    player = toPlayer(player)
    local game = playerToGame[player]
    if game == nil then
        return false
    end

    game.roles[player] = role
    lib.emitClient(player, lib.CLIENT_EVENT.GAME_ROLE_ASSIGNED, { role = role })

    if role ~= nil and revealTo ~= nil then
        for i = 1, #revealTo do
            local other = toPlayer(revealTo[i])
            if other ~= player and playerToGame[other] == game then
                lib.emitClient(other, lib.CLIENT_EVENT.GAME_ROLE_REVEALED, { player = player, role = role })
            end
        end
    end

    return true
end

---@param player unknown
---@return string?
local function getRole(player)
    player = toPlayer(player)
    local game = playerToGame[player]
    return game and game.roles[player]
end

---@param id integer
---@param role string
---@return integer[]
local function getPlayersWithRole(id, role)
    local list = {}
    local game = games[id]
    if game == nil then
        return list
    end

    for player, playerRole in pairs(game.roles) do
        if playerRole == role then
            list[#list + 1] = player
        end
    end
    return list
end

--- Sets a value of the mode's own state, synced to every player as `data` in the game state.
--- Use it for what the client needs to show, e.g. a gun game level or a bomb timer.
---@param id integer
---@param key string
---@param value any
local function setState(id, key, value)
    local game = games[id]
    if game == nil then
        return
    end

    game.data[key] = value
    syncState(game)
end

---@alias ZoneShape 'sphere' | 'cylinder' | 'rectangle'

---@class GameZoneOptions
---@field onEnter fun(player: integer?, entity: integer)? `player` is the entity's owner, nil for an unowned entity
---@field onExit fun(player: integer?, entity: integer)?

--- A zone that only the game's own players and entities trigger, removed when the game ends.
--- `data` takes the fields of the matching `lib.colshapes` constructor.
---@param id integer
---@param shape ZoneShape
---@param data ColshapeSphereProperties | ColshapeCylinderProperties | ColshapeRectangleProperties
---@param options GameZoneOptions
---@return CColshape?
local function addZone(id, shape, data, options)
    local game = games[id]
    if game == nil then
        return nil
    end

    -- The shape keeps the table, a config table shared by several games must stay untouched.
    data = table.clone(data)

    local function wrap(handler)
        if handler == nil then return nil end
        return function(entity)
            local owner = NetworkGetEntityOwner(entity)
            handler(owner > 0 and owner or nil, entity)
        end
    end

    data.bucket = game.bucket
    data.onEnter = wrap(options.onEnter)
    data.onExit = wrap(options.onExit)

    local newShape = shape == 'cylinder' and lib.colshapes.newCylinder or shape == 'rectangle' and lib.colshapes.newRectangle or lib.colshapes.newSphere
    local zone = newShape(data --[[@as any]])
    game.zones[#game.zones + 1] = zone
    return zone
end

--- Runs `handler` every `interval` ms from now until the game ends, e.g. a fall or goal check.
---@param id integer
---@param interval integer ms
---@param handler fun()
local function addTick(id, interval, handler)
    local game = games[id]
    if game == nil then
        return
    end

    CreateThread(function()
        while games[id] == game do
            handler()
            Wait(interval)
        end
    end)
end

--- Kills and deaths of a player in their current game.
---@param player unknown
---@return integer? kills, integer? deaths
local function getStats(player)
    player = toPlayer(player)
    local game = playerToGame[player]
    if game == nil then
        return nil, nil
    end
    return game.kills[player] or 0, game.deaths[player] or 0
end

--- The persistent record of a player in the data store of the game's mode, also still in
--- `playerLeft`. Call `saveData` after changing it.
---@param id integer
---@param player unknown
---@return table?
local function getData(id, player)
    local game = games[id]
    local license = GetLicense(tostring(toPlayer(player)))
    if game == nil or license == nil then
        return nil
    end
    return dbModeData.get(game.mode.store, license)
end

--- Saves the record from `getData`, writes are batched like stats.
---@param id integer
---@param player unknown
local function saveData(id, player)
    local game = games[id]
    local license = GetLicense(tostring(toPlayer(player)))
    if game ~= nil and license ~= nil then
        dbModeData.save(game.mode.store, license)
    end
end

--- Credits `killer` with the victim's next death when the game sees no killer itself,
--- e.g. a crash into another player's trail.
---@param victim unknown
---@param killer unknown
local function creditDeath(victim, killer)
    victim = toPlayer(victim)
    local game = playerToGame[victim]
    if game ~= nil then
        game.deathCredit[victim] = toPlayer(killer)
    end
end

return {
    addZone = addZone,
    addTick = addTick,
    setState = setState,
    setLoadout = setLoadout,
    getStats = getStats,
    getData = getData,
    saveData = saveData,
    positionsFrom = positionsFrom,
    creditDeath = creditDeath,
    getTeam = getTeam,
    setTeam = setTeam,
    getTeamPlayers = getTeamPlayers,
    getTeamScore = getTeamScore,
    addTeamScore = addTeamScore,
    setRole = setRole,
    getRole = getRole,
    getPlayersWithRole = getPlayersWithRole,
    spawnVehicle = spawnVehicle,
    getVehicles = getVehicles,
    deleteVehicle = deleteVehicle,
    getFromPlayer = getFromPlayer,
    hasPlayersInGames = hasPlayersInGames,
    getPlayers = getPlayers,
    getMode = getMode,
    getBucket = getBucket,
    create = create,
    join = join,
    leave = leave,
    respawn = respawn,
    replaceVehicle = replaceVehicle,
    endRound = endRound,
    endGame = endGame,
    reportDeath = reportDeath,
}
