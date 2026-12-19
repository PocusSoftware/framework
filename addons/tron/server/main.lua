local modes = core.gamemode
local config = require('addons.tron.config.shared')
local serverConfig = require('addons.tron.config.server')
local tron = require('addons.tron.shared.components')
local pickups = require('addons.tron.server.pickups')
local trails = require('addons.tron.server.trails')
local match = require('addons.tron.server.match')
local trailMath = require('addons.tron.shared.trails')

local TRON <const> = config.Tron
local SETTINGS <const> = serverConfig.Tron
local COLORS <const> = TRON.colors

local ecsCore = lib.ecs.core

---@return vector4[]
local function startPositions()
    local center = TRON.coords
    local heading = math.rad(center.w)
    local right = vec3(math.cos(heading), math.sin(heading), 0.0)

    ---@type vector4[]
    local positions = {}
    for i = 1, #COLORS do
        local step = i // 2
        local offset = (i % 2 == 0 and step or -step) * TRON.spacing
        local point = center.xyz + right * offset
        positions[i] = vec4(point.x, point.y, point.z, center.w)
    end
    return positions
end

lib.ecs.mode('tron', function(mode)
    mode:tickInterval(SETTINGS.tickInterval)

    mode:system(trailMath.endProtection)
    for _, system in ipairs(pickups) do
        if system.phase == nil then mode:system(system) end
    end
    mode:system(match.detectZoneExits)
    for _, system in ipairs(trails) do
        mode:system(system)
    end
    for _, system in ipairs(pickups) do
        if system.phase ~= nil then mode:system(system) end
    end
    for _, system in ipairs(match.systems) do
        mode:system(system)
    end
end)

modes.register({
    id = 'tron',
    label = lib.locale('tron.label'),
    requiredPlayers = 2,
    maxPlayers = #COLORS,
    joinPolicy = 'lobby',
    lobby = true,
    onDeath = 'none',
    hud = false,
    group = 'tron',
    extensions = { economy = { rewards = serverConfig.Rewards.tron } },
    options = {
        radioAnimation = false,
        musicEvent = 'BKR_DEADLINE_START_MUSIC',
    },
    spawnPoints = startPositions(),
    scoreboard = function(_, player)
        local world = lib.ecs.worldOf(player)
        if not world then return nil end
        local rider = world:find(ecsCore.Player, 'serverId', player)
        if rider == nil or not world:has(rider, tron.Rider) then return nil end

        local lives, color = world:read(rider, tron.Rider, 'lives'), world:read(rider, tron.Rider, 'color')
        return { text = lib.locale('tron.hud_lives', lives), colour = COLORS[color].hudColour }
    end,
    playerVehicle = { model = TRON.bike, type = 'bike' },
})
