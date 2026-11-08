local games = core.game
local config = require('addons.carfootball.config.shared')
local serverConfig = require('addons.carfootball.config.server')
local field = require('addons.carfootball.shared.field')

local FIELD <const> = config.CarFootball
local SETTINGS <const> = serverConfig.CarFootball
local GOAL_DELAY <const> = SETTINGS.goalDelay * 1000
local KICKOFF_DELAY <const> = SETTINGS.kickoffDelay * 1000
local RESPAWN_DELAY <const> = SETTINGS.respawnDelay * 1000
local BALL_CREATE_TIMEOUT <const> = SETTINGS.ballCreateTimeout * 1000
local LATE_BALL_GRACE <const> = 15000 ---@type integer ms a ball that was slow to exist is still watched for
local BALL_HASH <const> = joaat(FIELD.ball) & 0xFFFFFFFF
local BALL_DROP_HEIGHT <const> = 2.0
local ORPHAN_KEEP_ENTITY <const> = 2

---@class RocketGame
---@field running boolean the clock runs or overtime is on, false in the lobby and once finished
---@field overtime boolean
---@field endsAt integer? game timer when time runs out, nil while the clock is stopped
---@field remaining integer? ms left on the stopped clock, nil for an endless match
---@field kickoffToken integer
---@field ball integer? entity, only while it is in play
---@field ready table<integer, boolean> players whose car is on the field
---@field started boolean the lobby is over
---@field vehicle integer index into `CarFootball.vehicles`, picked in the lobby
---@field pickedAt integer? game timer of the last lobby pick

---@type table<integer, RocketGame>
local rocketGames = {}

---@param gameId integer
---@param event string
---@param payload table
local function emitToGame(gameId, event, payload)
    local players = games.getPlayers(gameId) or {}
    for i = 1, #players do
        lib.emitClient(players[i], event, payload)
    end
end

---@param gameId integer
local function broadcastState(gameId)
    local rocket = rocketGames[gameId]
    if rocket == nil then
        return
    end

    local ball = rocket.ball
    emitToGame(gameId, lib.CLIENT_EVENT.ROCKET_STATE, {
        running = rocket.running,
        overtime = rocket.overtime,
        timeLeft = rocket.endsAt and math.max(rocket.endsAt - GetGameTimer(), 0) or (not rocket.overtime and rocket.remaining or nil),
        ball = ball and DoesEntityExist(ball) and NetworkGetNetworkIdFromEntity(ball) or nil,
        scores = { a = games.getTeamScore(gameId, 'a') or 0, b = games.getTeamScore(gameId, 'b') or 0 },
        vehicle = rocket.vehicle,
    })
end

---@param rocket RocketGame
local function deleteBall(rocket)
    local ball = rocket.ball
    rocket.ball = nil
    if ball and DoesEntityExist(ball) then
        DeleteEntity(ball)
    end
end

---@param ball integer
local function discardBall(ball)
    if DoesEntityExist(ball) then
        DeleteEntity(ball)
        return
    end

    CreateThread(function()
        local timeout = GetGameTimer() + LATE_BALL_GRACE
        while GetGameTimer() < timeout do
            Wait(250)
            if DoesEntityExist(ball) then
                DeleteEntity(ball)
                return
            end
        end
    end)
end

---@param rocket RocketGame
local function pauseClock(rocket)
    if rocket.endsAt then
        rocket.remaining = math.max(rocket.endsAt - GetGameTimer(), 0)
        rocket.endsAt = nil
    end
end

---@param gameId integer
---@param token integer
local function spawnBall(gameId, token)
    local rocket = rocketGames[gameId]
    local position = field.toWorld(0.0, 0.0, BALL_DROP_HEIGHT)
    local ball = CreateObjectNoOffset(BALL_HASH, position.x, position.y, position.z, true, true, false)

    local timeout = GetGameTimer() + BALL_CREATE_TIMEOUT
    while not DoesEntityExist(ball) and GetGameTimer() < timeout do
        Wait(50)
    end

    if rocketGames[gameId] ~= rocket or rocket.kickoffToken ~= token or not DoesEntityExist(ball) then
        if not DoesEntityExist(ball) and rocketGames[gameId] == rocket and rocket.kickoffToken == token then
            print(('carfootball: failed to create ball %s for game %s'):format(FIELD.ball, gameId))
        end
        discardBall(ball)
        return
    end

    deleteBall(rocket)

    SetEntityOrphanMode(ball, ORPHAN_KEEP_ENTITY)
    SetEntityRoutingBucket(ball, games.getBucket(gameId) --[[@as integer]])
    rocket.ball = ball

    if not rocket.overtime and rocket.remaining then
        rocket.endsAt = GetGameTimer() + rocket.remaining
    end
    broadcastState(gameId)
end

---@param gameId integer
local function startKickoff(gameId)
    local rocket = rocketGames[gameId]
    rocket.kickoffToken += 1
    local token = rocket.kickoffToken

    deleteBall(rocket)
    pauseClock(rocket)

    for _, player in ipairs(games.getPlayers(gameId) or {}) do
        rocket.ready[player] = false
        games.respawn(gameId, player)
    end
    broadcastState(gameId)

    SetTimeout(KICKOFF_DELAY, function()
        if rocketGames[gameId] == rocket and rocket.kickoffToken == token and rocket.running then
            spawnBall(gameId, token)
        end
    end)
end

---@param gameId integer
---@param team string? nil is a draw
local function finishMatch(gameId, team)
    local rocket = rocketGames[gameId]
    rocket.running = false
    rocket.kickoffToken += 1
    deleteBall(rocket)

    local scoreA, scoreB = games.getTeamScore(gameId, 'a') or 0, games.getTeamScore(gameId, 'b') or 0
    local winners = team and table.clone(games.getTeamPlayers(gameId, team) or {}) or nil
    games.endGame(gameId, {
        winners = winners,
        draw = team == nil,
        notify = function(player)
            local ownTeam = games.getTeam(player)
            local own, other = scoreA, scoreB
            if ownTeam == 'b' then own, other = scoreB, scoreA end

            if team == nil then
                return { title = lib.locale('carfootball.draw_title'), description = lib.locale('carfootball.score', own, other), type = 'info' }
            end
            if ownTeam == team then
                return { title = lib.locale('carfootball.won_title'), description = lib.locale('carfootball.score', own, other), type = 'success' }
            end
            return { title = lib.locale('carfootball.lost_title'), description = lib.locale('carfootball.score', own, other), type = 'error' }
        end,
    })
end

---@param gameId integer
---@param team string
local function scoreGoal(gameId, team)
    local rocket = rocketGames[gameId]
    rocket.kickoffToken += 1
    local token = rocket.kickoffToken

    pauseClock(rocket)
    games.addTeamScore(gameId, team, 1)

    local ball = rocket.ball
    local coords = ball and DoesEntityExist(ball) and GetEntityCoords(ball) or nil
    deleteBall(rocket)
    emitToGame(gameId, lib.CLIENT_EVENT.ROCKET_GOAL_SCORED, { team = team, coords = coords })
    broadcastState(gameId)

    SetTimeout(GOAL_DELAY, function()
        if rocketGames[gameId] ~= rocket or rocket.kickoffToken ~= token then
            return
        end

        if rocket.overtime then
            finishMatch(gameId, team)
        else
            startKickoff(gameId)
        end
    end)
end

---@param gameId integer
local function handleTimeUp(gameId)
    local rocket = rocketGames[gameId]
    local scoreA, scoreB = games.getTeamScore(gameId, 'a') or 0, games.getTeamScore(gameId, 'b') or 0
    if scoreA ~= scoreB then
        finishMatch(gameId, scoreA > scoreB and 'a' or 'b')
        return
    end

    rocket.overtime = true
    rocket.endsAt = nil
    emitToGame(gameId, lib.CLIENT_EVENT.ROCKET_OVERTIME_STARTED, {})
    broadcastState(gameId)
end

---@param gameId integer
---@param player integer
local function scheduleRespawn(gameId, player)
    local rocket = rocketGames[gameId]
    rocket.ready[player] = false

    SetTimeout(RESPAWN_DELAY, function()
        if rocketGames[gameId] == rocket and games.getFromPlayer(player) == gameId then
            games.respawn(gameId, player)
        end
    end)
end

---@param gameId integer
---@param rocket RocketGame
local function updateGame(gameId, rocket)
    local fallHeight = FIELD.center.z - FIELD.fallDepth

    for player, ready in pairs(rocket.ready) do
        local ped = ready and GetPlayerPed(tostring(player)) or 0
        if ped ~= 0 and GetEntityCoords(ped).z < fallHeight then
            scheduleRespawn(gameId, player)
        end
    end

    if not rocket.running then
        return
    end

    if rocket.endsAt and GetGameTimer() >= rocket.endsAt then
        handleTimeUp(gameId)
        if not rocket.running then
            return
        end
    end

    local ball = rocket.ball
    if ball == nil then
        return
    end

    if not DoesEntityExist(ball) then
        startKickoff(gameId)
        return
    end

    local position = GetEntityCoords(ball)
    local goalOf = field.goalAt(position)
    if goalOf then
        scoreGoal(gameId, goalOf == 'a' and 'b' or 'a')
    elseif position.z < fallHeight then
        startKickoff(gameId)
    end
end

return {
    games = rocketGames,
    broadcastState = broadcastState,
    deleteBall = deleteBall,
    startKickoff = startKickoff,
    scheduleRespawn = scheduleRespawn,
    updateGame = updateGame,
}
