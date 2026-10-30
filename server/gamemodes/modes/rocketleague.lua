local modes = require('server.gamemodes.modes')
local games = require('server.gamemodes.games')
local config = require('shared.config')
local serverConfig = require('server.config')
local field = require('shared.rocketleague')

local FIELD <const> = config.RocketLeague
local SETTINGS <const> = serverConfig.RocketLeague
local TEAM_SIZE <const> = SETTINGS.teamSize
local MAX_TEAM_SIZE <const> = 4
local MATCH_DURATION <const> = SETTINGS.matchDuration * 1000
local GOAL_DELAY <const> = SETTINGS.goalDelay * 1000
local KICKOFF_DELAY <const> = SETTINGS.kickoffDelay * 1000
local RESPAWN_DELAY <const> = SETTINGS.respawnDelay * 1000
local PICK_COOLDOWN <const> = 1000 -- ms between lobby car picks
local BALL_CREATE_TIMEOUT <const> = SETTINGS.ballCreateTimeout * 1000
local LATE_BALL_GRACE <const> = 15000 -- ms a ball that never showed up is still watched for
local TICK_INTERVAL <const> = SETTINGS.tickInterval
local BALL_HASH <const> = joaat(FIELD.ball) & 0xFFFFFFFF
local BALL_DROP_HEIGHT <const> = 2.0
local ORPHAN_KEEP_ENTITY <const> = 2

---@param sign number -1 for team a, 1 for team b
---@return vector4[]
local function kickoffPositions(sign)
    local heading = FIELD.center.w + (sign > 0 and 180.0 or 0.0)
    local positions = {}
    for i = 1, MAX_TEAM_SIZE do
        local step = i // 2
        local side = (i % 2 == 0 and step or -step) * FIELD.spacing
        local point = field.toWorld(sign * FIELD.kickoffDistance, side, FIELD.spawnHeight)
        positions[i] = vec4(point.x, point.y, point.z, heading)
    end
    return positions
end

---@class RocketGame
---@field running boolean the clock runs or overtime is on, false in the lobby and once finished
---@field overtime boolean
---@field endsAt integer? game timer when time runs out, nil while the clock is stopped
---@field remaining integer ms left on the stopped clock
---@field kickoffToken integer
---@field ball integer? entity, only while it is in play
---@field ready table<integer, boolean> players whose car is on the field
---@field started boolean the lobby is over
---@field vehicle integer index into `RocketLeague.vehicles`, picked in the lobby
---@field pickedAt integer? game timer of the last lobby pick

---@type table<integer, RocketGame>
local rocketGames = {}

---@param gameId integer
---@param event string
---@param payload table
local function emitAll(gameId, event, payload)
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
    emitAll(gameId, lib.CLIENT_EVENT.ROCKET_STATE, {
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

--- Deletes a ball that was dropped for nothing. One that was slow to exist is deleted the moment
--- it does, or it would stay behind as a second ball.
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

--- Stops the clock, it runs again once the ball drops.
---@param rocket RocketGame
local function stopClock(rocket)
    if rocket.endsAt then
        rocket.remaining = math.max(rocket.endsAt - GetGameTimer(), 0)
        rocket.endsAt = nil
    end
end

--- Drops a new ball on the centre spot and starts the clock again.
---@param gameId integer
---@param token integer
local function dropBall(gameId, token)
    local rocket = rocketGames[gameId]
    local position = field.toWorld(0.0, 0.0, BALL_DROP_HEIGHT)
    local ball = CreateObjectNoOffset(BALL_HASH, position.x, position.y, position.z, true, true, false)

    -- The server asks a client to create it, it exists a moment later.
    local timeout = GetGameTimer() + BALL_CREATE_TIMEOUT
    while not DoesEntityExist(ball) and GetGameTimer() < timeout do
        Wait(50)
    end

    if rocketGames[gameId] ~= rocket or rocket.kickoffToken ~= token or not DoesEntityExist(ball) then
        if not DoesEntityExist(ball) and rocketGames[gameId] == rocket and rocket.kickoffToken == token then
            print(('rocketleague: failed to create ball %s for game %s'):format(FIELD.ball, gameId))
        end
        discardBall(ball)
        return
    end

    -- Never two at once, whatever the old one still is.
    deleteBall(rocket)

    SetEntityOrphanMode(ball, ORPHAN_KEEP_ENTITY)
    SetEntityRoutingBucket(ball, games.getBucket(gameId) --[[@as integer]])
    rocket.ball = ball

    if not rocket.overtime then
        rocket.endsAt = GetGameTimer() + rocket.remaining
    end
    broadcastState(gameId)
end

--- Puts every car back on its kickoff row and drops the ball once the countdown is over.
---@param gameId integer
local function kickoff(gameId)
    local rocket = rocketGames[gameId]
    rocket.kickoffToken += 1
    local token = rocket.kickoffToken

    deleteBall(rocket)
    stopClock(rocket)

    for _, player in ipairs(games.getPlayers(gameId) or {}) do
        rocket.ready[player] = false
        games.respawn(gameId, player)
    end
    broadcastState(gameId)

    SetTimeout(KICKOFF_DELAY, function()
        if rocketGames[gameId] == rocket and rocket.kickoffToken == token and rocket.running then
            dropBall(gameId, token)
        end
    end)
end

---@param gameId integer
---@param team string? nil is a draw
local function finish(gameId, team)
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
                return { title = lib.locale('rocketleague.draw_title'), description = lib.locale('rocketleague.score', own, other), type = 'info' }
            end
            if ownTeam == team then
                return { title = lib.locale('rocketleague.won_title'), description = lib.locale('rocketleague.score', own, other), type = 'success' }
            end
            return { title = lib.locale('rocketleague.lost_title'), description = lib.locale('rocketleague.score', own, other), type = 'error' }
        end,
    })
end

--- `team` scored a goal. In overtime it wins, otherwise the next kickoff follows.
---@param gameId integer
---@param team string
local function goal(gameId, team)
    local rocket = rocketGames[gameId]
    rocket.kickoffToken += 1
    local token = rocket.kickoffToken

    stopClock(rocket)
    games.addTeamScore(gameId, team, 1)

    -- The ball pops in the net: gone at once, every client shows the explosion where it was.
    local ball = rocket.ball
    local coords = ball and DoesEntityExist(ball) and GetEntityCoords(ball) or nil
    deleteBall(rocket)
    emitAll(gameId, lib.CLIENT_EVENT.ROCKET_GOAL, { team = team, coords = coords })
    broadcastState(gameId)

    SetTimeout(GOAL_DELAY, function()
        if rocketGames[gameId] ~= rocket or rocket.kickoffToken ~= token then
            return
        end

        if rocket.overtime then
            finish(gameId, team)
        else
            kickoff(gameId)
        end
    end)
end

--- Time is up: the team ahead wins, a tie goes to overtime where the next goal wins.
---@param gameId integer
local function timeUp(gameId)
    local rocket = rocketGames[gameId]
    local scoreA, scoreB = games.getTeamScore(gameId, 'a') or 0, games.getTeamScore(gameId, 'b') or 0
    if scoreA ~= scoreB then
        finish(gameId, scoreA > scoreB and 'a' or 'b')
        return
    end

    rocket.overtime = true
    rocket.endsAt = nil
    emitAll(gameId, lib.CLIENT_EVENT.ROCKET_OVERTIME, {})
    broadcastState(gameId)
end

---@param gameId integer
---@param player integer
local function respawnLater(gameId, player)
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
local function tick(gameId, rocket)
    local fallHeight = FIELD.center.z - FIELD.fallDepth

    for player, ready in pairs(rocket.ready) do
        local ped = ready and GetPlayerPed(tostring(player)) or 0
        if ped ~= 0 and GetEntityCoords(ped).z < fallHeight then
            respawnLater(gameId, player)
        end
    end

    if not rocket.running then
        return
    end

    if rocket.endsAt and GetGameTimer() >= rocket.endsAt then
        timeUp(gameId)
        if not rocket.running then
            return
        end
    end

    local ball = rocket.ball
    if ball == nil then
        return
    end

    if not DoesEntityExist(ball) then
        kickoff(gameId)
        return
    end

    local position = GetEntityCoords(ball)
    local goalOf = field.goalAt(position)
    if goalOf then
        -- A ball in team a's goal is a goal for team b.
        goal(gameId, goalOf == 'a' and 'b' or 'a')
    elseif position.z < fallHeight then
        kickoff(gameId)
    end
end

--- Anyone in the lobby picks the car everybody plays with.
lib.onServer(lib.SERVER_EVENT.ROCKET_VEHICLE_PICKED, function(src, payload)
    local gameId = games.getFromPlayer(src)
    local rocket = gameId and rocketGames[gameId]
    local index = payload.index
    if not rocket or rocket.started or FIELD.vehicles[index] == nil then
        return
    end

    -- A respawn deletes and spawns every car, so quick presses wait for the last one to settle.
    local now = GetGameTimer()
    if index == rocket.vehicle or rocket.pickedAt and now - rocket.pickedAt < PICK_COOLDOWN then
        return
    end

    rocket.vehicle, rocket.pickedAt = index, now
    broadcastState(gameId --[[@as integer]])

    -- The lobby cars were spawned with the old pick, swap them for the new one.
    for _, player in ipairs(games.getPlayers(gameId) or {}) do
        rocket.ready[player] = false
        games.respawn(gameId, player)
    end
end)

--- A player's spawn finished: their car is on the field, falling off counts from now.
lib.onServer(lib.SERVER_EVENT.PLAYER_SPAWNED, function(src)
    local gameId = games.getFromPlayer(src)
    local rocket = gameId and rocketGames[gameId]
    if rocket and rocket.ready[src] ~= nil then
        rocket.ready[src] = true
    end
end)

modes.register({
    id = 'rocketleague',
    label = 'Car Football',
    requiredPlayers = SETTINGS.soloTest and 1 or TEAM_SIZE * 2,
    maxPlayers = MAX_TEAM_SIZE * 2,
    joinPolicy = 'lobby',
    lobby = true,
    countdown = true,
    onDeath = 'none',
    hud = false, -- draws its own timer bars
    group = 'rocketleague',
    rewards = serverConfig.Rewards.rocketleague,
    teams = {
        { id = 'a', label = FIELD.teams.a.label, spawnPoints = kickoffPositions(-1), hudColour = FIELD.teams.a.hudColour },
        { id = 'b', label = FIELD.teams.b.label, spawnPoints = kickoffPositions(1), hudColour = FIELD.teams.b.hudColour },
    },
    -- Kills mean nothing here, the rows only show the team colour.
    scoreboard = function()
        return { text = '' }
    end,
    playerVehicle = function(gameId)
        local rocket = rocketGames[gameId]
        return { model = FIELD.vehicles[rocket and rocket.vehicle or 1].model }
    end,
    events = {
        gameCreated = function(gameId)
            local rocket = { running = false, overtime = false, remaining = MATCH_DURATION, kickoffToken = 0, ready = {}, started = false, vehicle = 1 }
            rocketGames[gameId] = rocket

            games.addTick(gameId, TICK_INTERVAL, function()
                tick(gameId, rocket)
            end)
        end,

        gameStarted = function(gameId)
            rocketGames[gameId].started = true
            rocketGames[gameId].running = true
            kickoff(gameId)
        end,

        gameEnded = function(gameId)
            local rocket = rocketGames[gameId]
            if rocket then
                deleteBall(rocket)
            end
            rocketGames[gameId] = nil
        end,

        playerJoined = function(gameId, player)
            rocketGames[gameId].ready[player] = false
            broadcastState(gameId)
        end,

        playerLeft = function(gameId, player)
            local rocket = rocketGames[gameId]
            if rocket == nil then
                return
            end

            rocket.ready[player] = nil
            lib.emitClient(player, lib.CLIENT_EVENT.ROCKET_STATE, {})

            local teamA, teamB = games.getTeamPlayers(gameId, 'a') or {}, games.getTeamPlayers(gameId, 'b') or {}
            if #teamA == 0 or #teamB == 0 then
                games.endGame(gameId, {
                    notify = { title = lib.locale('rocketleague.match_ended_title'), description = lib.locale('rocketleague.match_ended'), type = 'error' },
                })
                return
            end

            broadcastState(gameId)
        end,

        vehicleSpawned = function(gameId, vehicle, owner)
            local team = owner and games.getFromPlayer(owner) == gameId and games.getTeam(owner)
            local teamConfig = team and FIELD.teams[team]
            if not teamConfig then
                return
            end

            local r, g, b = table.unpack(teamConfig.rgb)
            SetVehicleCustomPrimaryColour(vehicle, r, g, b)
            SetVehicleCustomSecondaryColour(vehicle, r, g, b)
            SetVehicleNumberPlateText(vehicle, teamConfig.label:upper())
        end,

        playerDied = function(gameId, player)
            if rocketGames[gameId] then
                respawnLater(gameId, player)
            end
        end,
    },
})
