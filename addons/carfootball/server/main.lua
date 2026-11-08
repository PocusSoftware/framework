local modes = core.gamemode
local games = core.game
local config = require('addons.carfootball.config.shared')
local serverConfig = require('addons.carfootball.config.server')
local field = require('addons.carfootball.shared.field')
local match = require('addons.carfootball.server.match')

local FIELD <const> = config.CarFootball
local SETTINGS <const> = serverConfig.CarFootball
local TEAM_SIZE <const> = SETTINGS.teamSize
local MAX_TEAM_SIZE <const> = 4
local MATCH_DURATION <const> = SETTINGS.matchDuration * 1000
local PICK_COOLDOWN <const> = 1000 ---@type integer ms between lobby car picks, each swaps every car
local TICK_INTERVAL <const> = SETTINGS.tickInterval

local rocketGames = match.games

---@param sign number -1 for team a, 1 for team b
---@return vector4[]
local function getKickoffPositions(sign)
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

lib.onServer(lib.SERVER_EVENT.ROCKET_VEHICLE_PICKED, function(src, payload)
    local gameId = games.getFromPlayer(src)
    if not gameId then return end
    local rocket = rocketGames[gameId]
    local index = payload.index
    if not rocket or rocket.started or FIELD.vehicles[index] == nil then
        return
    end

    local now = GetGameTimer()
    if index == rocket.vehicle or rocket.pickedAt and now - rocket.pickedAt < PICK_COOLDOWN then
        return
    end

    rocket.vehicle, rocket.pickedAt = index, now
    match.broadcastState(gameId)

    for _, player in ipairs(games.getPlayers(gameId) or {}) do
        games.replaceVehicle(gameId, player)
    end
end)

lib.onServer(lib.SERVER_EVENT.PLAYER_SPAWNED, function(src)
    local gameId = games.getFromPlayer(src)
    local rocket = gameId and rocketGames[gameId]
    if rocket and rocket.ready[src] ~= nil then
        rocket.ready[src] = true
    end
end)

modes.register({
    id = 'carfootball',
    label = lib.locale('carfootball.label'),
    requiredPlayers = SETTINGS.soloTest and 1 or TEAM_SIZE * 2,
    maxPlayers = MAX_TEAM_SIZE * 2,
    joinPolicy = 'lobby',
    lobby = true,
    countdown = true,
    onDeath = 'none',
    noDamage = true,
    hud = false,
    group = 'carfootball',
    rewards = serverConfig.Rewards.carfootball,
    options = { music = 'AW_LOBBY_MUSIC_START', noMouseSteering = true },
    teams = {
        { id = 'a', label = lib.locale('carfootball.teams.a'), spawnPoints = getKickoffPositions(-1), hudColour = FIELD.teams.a.hudColour },
        { id = 'b', label = lib.locale('carfootball.teams.b'), spawnPoints = getKickoffPositions(1), hudColour = FIELD.teams.b.hudColour },
    },
    scoreboard = function()
        return { text = '' }
    end,
    playerVehicle = function(gameId)
        local rocket = rocketGames[gameId]
        return { model = FIELD.vehicles[rocket and rocket.vehicle or 1].model }
    end,
    events = {
        gameCreated = function(gameId)
            local rocket = { running = false, overtime = false, remaining = MATCH_DURATION > 0 and MATCH_DURATION or nil, kickoffToken = 0, ready = {}, started = false, vehicle = 1 }
            rocketGames[gameId] = rocket

            games.addTick(gameId, TICK_INTERVAL, function()
                match.updateGame(gameId, rocket)
            end)
        end,

        gameStarted = function(gameId)
            local rocket = rocketGames[gameId]
            rocket.started, rocket.running = true, true
            match.startKickoff(gameId)
        end,

        gameEnded = function(gameId)
            local rocket = rocketGames[gameId]
            if rocket then
                match.deleteBall(rocket)
            end
            rocketGames[gameId] = nil
        end,

        playerJoined = function(gameId, player)
            rocketGames[gameId].ready[player] = false
            match.broadcastState(gameId)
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
                    notify = { title = lib.locale('carfootball.match_ended_title'), description = lib.locale('carfootball.match_ended'), type = 'error' },
                })
                return
            end

            match.broadcastState(gameId)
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
            SetVehicleNumberPlateText(vehicle, lib.locale('carfootball.teams.' .. team):upper())
        end,

        playerDied = function(gameId, player)
            if rocketGames[gameId] then
                match.scheduleRespawn(gameId, player)
            end
        end,
    },
})
