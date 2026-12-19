local safezone = require('core.server.gamemodes.games.safezone')
local config = require('core.config.shared')
local serverConfig = require('core.config.server')
local buckets = require('core.server.gamemodes.buckets')
local vehicles = require('core.server.gamemodes.vehicles')
local peds = require('core.server.gamemodes.peds')
local store = require('core.server.gamemodes.games.state')
local spawning = require('core.server.gamemodes.games.spawning')
local teamSetup = require('core.server.gamemodes.games.teams')
local gameEcs = require('core.server.gamemodes.ecs')

local games, playerToGame, toPlayer, pushIndexed, removeIndexed, syncState, emit, after in store
local spawnPlayer, spawnModeVehicles in spawning
local createTeams, smallestTeam, assignTeam in teamSetup

---@class GameResult
---@field winners integer[]? With winners or `draw`, every player gets the end screen.
---@field draw boolean? Nobody won, the end screen shows a draw.
---@field positions table<integer, integer>? Placement per player for the end screen, see `positionsFrom`.
---@field notify (NotifyOptions | fun(player: integer): NotifyOptions?)? Sent to every player still in the game.

---@class CreateOptions
---@field teamLabels table<string, string>? Display names for this match only.
---@field teams table<integer, string>? Team id per player, the rest are balanced.

local LOBBY_COUNTDOWN <const> = serverConfig.Gamemodes.lobbyCountdown
local RESULT_DURATION <const> = serverConfig.Gamemodes.resultDuration * 1000

local nextGameId = 0

---@param bucket integer
local function sweepBucketObjects(bucket)
    ---@type integer[]
    local objects = GetAllObjects()
    for i = 1, #objects do
        local obj = objects[i]
        if GetEntityRoutingBucket(obj) == bucket then
            DeleteEntity(obj)
        end
    end
end

---@type fun(id: integer)
local startRound
local endRound
local endGame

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
    gameEcs.emit(game, lib.ecs.core.RoundStarted, game.round, GetGameTimer())

    if duration > 0 then
        after(id, duration, function()
            endRound(id)
        end, 'round')
    end
end

---@param id integer
function endRound(id)
    local game = games[id]
    if game == nil or game.state ~= 'running' or game.round == nil then
        return
    end

    game.roundToken += 1
    game.roundEndsAt = nil
    game.mode.events.roundEnded(id, game.round)
    gameEcs.emitNow(game, lib.ecs.core.RoundEnded, game.round, GetGameTimer())
    vehicles.deleteAll(id)
    peds.deleteAll(id)
    sweepBucketObjects(game.bucket)
    if game.safezone then sweepBucketObjects(game.safezone.bucket) end

    if game.round >= game.mode.rounds.count then
        game.mode.events.matchEnded(id)
        gameEcs.emitNow(game, lib.ecs.core.MatchEnded, GetGameTimer())
        endGame(id)
        return
    end

    startRound(id)
end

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
    peds.deleteAll(id)
    sweepBucketObjects(game.bucket)
    if game.safezone then sweepBucketObjects(game.safezone.bucket) end
    for i = 1, #game.zones do
        game.zones[i]:remove()
    end

    lib.hook.emit('game:destroyed', id, game.mode)
    game.mode.events.gameEnded(id, result)
    gameEcs.destroy(game)
end

---@param game Game
---@param player integer
---@param teamId string?
local function addPlayer(game, player, teamId)
    playerToGame[player] = game

    pushIndexed(game.players, game.playerIndex, player)
    game.nextSpawnIndex += 1
    game.spawnIndex[player] = game.nextSpawnIndex

    local teams = game.teams
    if teams then
        assignTeam(game, player, teamId and teams[teamId] and teamId or smallestTeam(game))
    end

    SetPlayerRoutingBucket(tostring(player), game.safezone and game.safezone.bucket or game.bucket)
    if teams == nil then
        syncState(game)
    end
    game.mode.events.playerJoined(game.id, player)
    gameEcs.addPlayer(game, player)

    if game.state == 'lobby' and game.mode.lobby then
        lib.emitClient(player, lib.CLIENT_EVENT.GAME_LOBBY, {
            label = game.mode.label,
            timeLeft = math.max(game.lobbyEndsAt - GetGameTimer(), 0),
        })
    end

    local state = game.state
    if state == 'running' and game.round == nil or state == 'lobby' and game.mode.lobby then
        spawnPlayer(game, player)
    end
end

---@param player integer|string
local function leave(player)
    player = toPlayer(player)

    local game = playerToGame[player]
    if game == nil then
        return
    end

    playerToGame[player] = nil
    game.spawnIndex[player] = nil
    if game.safezone then game.safezone.pending[player] = nil end
    vehicles.deleteOwned(game.id, player)
    removeIndexed(game.players, game.playerIndex, player)

    if game.playerTeam[player] ~= nil then
        local team = game.teams[game.playerTeam[player]]
        removeIndexed(team.players, team.playerIndex, player)
        game.playerTeam[player] = nil
    end
    syncState(game)

    game.deathCredit[player] = nil

    if game.roles[player] ~= nil then
        game.roles[player] = nil
        lib.emitClient(player, lib.CLIENT_EVENT.GAME_ROLE_ASSIGNED, {})
    end

    SetPlayerRoutingBucket(tostring(player), 0)
    lib.hook.emit('game:playerLeft', game.id, game.mode, player)
    game.mode.events.playerLeft(game.id, player)
    gameEcs.removePlayer(game, player)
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
---@param winnerIds integer[]
local function sendResult(game, player, result, winners, winnerIds)
    local extensions = { winners = #winnerIds > 0 and winnerIds or nil }
    lib.hook.emit('game:result', game.id, game.mode, player, extensions)
    local outcome = result.draw and 'draw' or (winners[player] and 'won' or 'lost')
    lib.emitClient(player, lib.CLIENT_EVENT.GAME_RESULT, {
        outcome = outcome,
        label = game.mode.label,
        extensions = next(extensions) and extensions or nil,
        position = result.positions and result.positions[player],
    })
end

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

    ---@type table<integer, boolean>, integer[]
    local winners, winnerIds = {}, {}
    if result and not result.draw then
        for _, winner in ipairs(result.winners or {}) do
            if not winners[winner] and playerToGame[winner] == game then
                winners[winner] = true
                winnerIds[#winnerIds + 1] = winner
                lib.hook.emit('game:won', id, game.mode, winner)
            end
        end
    end

    local celebrate = result ~= nil and (result.winners ~= nil or result.draw == true)
    local notify = result?.notify
    ---@type integer[]
    local players = table.move(game.players, 1, #game.players, 1, {})

    for i = 1, #players do
        local player = players[i]
        local options = type(notify) == 'function' and notify(player) or notify
        if options then
            lib.notify(player, options --[[@as NotifyOptions]])
        end
        if celebrate then
            sendResult(game, player, result --[[@as GameResult]], winners, winnerIds)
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

    SetTimeout(RESULT_DURATION, finish)
end

---@param scores table<integer, number>
---@return table<integer, integer>
local function positionsFrom(scores)
    ---@type integer[]
    local order = {}
    for player in pairs(scores) do
        order[#order + 1] = player
    end
    table.sort(order, function(a, b) return scores[a] > scores[b] end)

    ---@type table<integer, integer>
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
        emit(id, lib.CLIENT_EVENT.GAME_LOBBY, {})
    end
    game.spawnedOnStart = {}
    game.mode.events.gameStarted(id)
    local spawnedOnStart = game.spawnedOnStart --[[@as table<integer, boolean>]]
    game.spawnedOnStart = nil
    if games[id] ~= game or game.state ~= 'running' then return end
    gameEcs.emit(game, lib.ecs.core.GameStarted, GetGameTimer())

    if game.mode.rounds then
        startRound(id)
        return
    end

    spawnModeVehicles(game)
    if game.mode.spawnOnStart == false then return end
    for i = 1, #game.players do
        local player = game.players[i]
        if not spawnedOnStart[player] then
            spawnPlayer(game, player)
        end
    end
end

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
        playerIndex = {},
        spawnIndex = {},
        nextSpawnIndex = 0,
        roundToken = 0,
        teams = createTeams(gamemode),
        playerTeam = {},
        roles = {},
        deathCredit = {},
        kills = {},
        deaths = {},
        data = {},
        zones = {},
        lobbyEndsAt = GetGameTimer() + LOBBY_COUNTDOWN * 1000,
    }
    if game.teams and options and options.teamLabels then
        for teamId, label in pairs(options.teamLabels) do
            if game.teams[teamId] then game.teams[teamId].label = label end
        end
    end
    games[id] = game
    if gamemode.options.safezone then safezone.create(game, gamemode.options.safezone) end
    gamemode.gameIds[#gamemode.gameIds + 1] = id

    gameEcs.create(game)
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

    after(id, LOBBY_COUNTDOWN * 1000, function()
        begin(id)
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

---@param id integer
---@param player integer|string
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
    startRound = startRound,
    endRound = endRound,
    endGame = endGame,
    positionsFrom = positionsFrom,
    create = create,
    join = join,
    leave = leave,
}
