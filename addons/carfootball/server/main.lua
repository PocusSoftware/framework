local modes = core.gamemode
local config = require('addons.carfootball.config.shared')
local serverConfig = require('addons.carfootball.config.server')
local field = require('addons.carfootball.shared.field')
local carfootball = require('addons.carfootball.shared.components')
local balls = require('addons.carfootball.server.ball')
local match = require('addons.carfootball.server.match')
local drivers = require('addons.carfootball.server.drivers')

local ecsCore = lib.ecs.core

local FIELD <const> = config.CarFootball
local SETTINGS <const> = serverConfig.CarFootball
local TEAM_SIZE <const> = SETTINGS.teamSize
local MAX_TEAM_SIZE <const> = 4

---@param sign number -1 for team a, 1 for team b
---@return vector4[]
local function getKickoffPositions(sign)
    local heading = FIELD.center.w + (sign > 0 and 180.0 or 0.0)
    ---@type vector4[]
    local positions = {}
    for i = 1, MAX_TEAM_SIZE do
        local step = i // 2
        local side = (i % 2 == 0 and step or -step) * FIELD.spacing
        local point = field.toWorld(sign * FIELD.kickoffDistance, side, FIELD.spawnHeight)
        positions[i] = vec4(point.x, point.y, point.z, heading)
    end
    return positions
end

lib.ecs.mode('carfootball', function(mode)
    mode:tickInterval(SETTINGS.tickInterval)

    mode:system(match.detectTimeUp)
    mode:system(balls.detectGoals)
    mode:system(balls.detectBallFalls)
    mode:system(balls.detectBallVanished)
    mode:system(drivers.detectDriverFalls)
    for _, system in ipairs(match.systems) do
        mode:system(system)
    end
    for _, system in ipairs(drivers.systems) do
        mode:system(system)
    end
    mode:system(balls.createBall)
    mode:system(balls.resolvePendingBalls)
    mode:system(drivers.paintVehicles)
end)

lib.onServer(lib.SERVER_EVENT.ROCKET_VEHICLE_PICKED, function(src, payload)
    local world = lib.ecs.worldOf(src)
    if world == nil or world.mode ~= 'carfootball' or math.type(payload.index) ~= 'integer' then return end

    local driver = world:find(ecsCore.Player, 'serverId', src)
    if driver then
        world:emit(carfootball.VehiclePickRequested, driver, payload.index)
    end
end)

modes.register({
    id = 'carfootball',
    label = lib.locale('carfootball.label'),
    requiredPlayers = TEAM_SIZE * 2,
    maxPlayers = MAX_TEAM_SIZE * 2,
    joinPolicy = 'lobby',
    lobby = true,
    spawnOnStart = false,
    countdown = true,
    onDeath = 'none',
    noDamage = true,
    hud = false,
    group = 'carfootball',
    extensions = { economy = { rewards = serverConfig.Rewards.carfootball } },
    options = {
        radioAnimation = false,
        musicEvent = 'AW_LOBBY_MUSIC_START',
        noMouseSteering = true,
    },
    teams = {
        { id = 'a', label = lib.locale('carfootball.teams.a'), spawnPoints = getKickoffPositions(-1), hudColour = FIELD.teams.a.hudColour },
        { id = 'b', label = lib.locale('carfootball.teams.b'), spawnPoints = getKickoffPositions(1), hudColour = FIELD.teams.b.hudColour },
    },
    scoreboard = function(gameId, player)
        local team = core.game.getTeam(player)
        if not team then return nil end
        local score = core.game.getTeamScore(gameId, team) or 0
        return { text = lib.locale('carfootball.teams.' .. team) .. '  ' .. score }
    end,
    playerVehicle = function(gameId)
        local world = lib.ecs.worldOfGame(gameId)
        local index = world and world:readResource(carfootball.VehicleChoice, 'vehicleIndex') or 1
        return { model = FIELD.vehicles[index].model }
    end,
})
