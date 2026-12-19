local modes = core.gamemode
local config = require('addons.sumo.config.shared')
local serverConfig = require('addons.sumo.config.server')
local sumo = require('addons.sumo.shared.components')
local fighters = require('addons.sumo.server.fighters')
local rounds = require('addons.sumo.server.rounds')

local SUMO <const> = config.Sumo
local SETTINGS <const> = serverConfig.Sumo
local COLORS <const> = SUMO.colors

local ecsCore = lib.ecs.core

---@return vector4[]
local function startPositions()
    local count = #COLORS
    local center = SUMO.center
    ---@type vector4[]
    local positions = {}

    for i = 1, count do
        local slot, bits, n = 0, i - 1, count // 2
        while n > 0 do
            if bits & 1 == 1 then slot += n end
            bits = bits >> 1
            n = n // 2
        end

        local angle = slot / count * math.pi * 2
        local point = center.xy + vec2(math.cos(angle), math.sin(angle)) * SUMO.startRadius
        positions[i] = vec4(point.x, point.y, center.z, math.deg(angle) + 90.0)
    end
    return positions
end

lib.onServer(lib.SERVER_EVENT.SUMO_PICK_VEHICLE, function(src, payload)
    if payload.step ~= 1 and payload.step ~= -1 then return end
    local world = lib.ecs.worldOf(src)
    if not world or (world.mode ~= 'sumo' and world.mode ~= 'sumo_remix') then return end
    local fighter = world:find(ecsCore.Player, 'serverId', src)
    if fighter then world:emit(sumo.VehiclePicked, fighter, payload.step) end
end)

local function playerVehicle(gameId, player)
    local world = lib.ecs.worldOfGame(gameId)
    local vehicle = SUMO.vehicles[1]
    if world then
        local fighter = world:find(ecsCore.Player, 'serverId', player)
        if fighter and world:has(fighter, sumo.Fighter) then
            local index = world:read(fighter, sumo.Fighter, 'vehicle')
            vehicle = SUMO.vehicles[index] or vehicle
        end
    end
    return { model = vehicle.model }
end

local function register(id, remix)
    lib.ecs.mode(id, function(mode)
        mode:tickInterval(SETTINGS.tickInterval)

        mode:system({
            name = 'ConfigureSumo',
            receives = { ecsCore.PlayerJoined },
            resources = { read = { ecsCore.Game }, write = { sumo.Match } },
            run = function(ctx)
                if ctx.received(ecsCore.PlayerJoined).count == 0 then return end
                ctx.setResource(sumo.Match, 'remix', remix)
                ctx.setResource(sumo.Match, 'firstLayout', (ctx.resource(ecsCore.Game).id - 1) % #SUMO.layouts + 1)
            end,
        })
        mode:system(fighters.pickVehicle)
        mode:system(fighters.detectRingExits)
        mode:system(fighters.addFighters)
        mode:system(fighters.markFightersReady)
        for _, system in ipairs(rounds.systems) do
            mode:system(system)
        end
        mode:system(fighters.paintVehicles)
    end)

    modes.register({
        id = id,
        label = lib.locale(remix and 'sumo.remix' or 'sumo.label'),
        requiredPlayers = 2,
        maxPlayers = #COLORS,
        joinPolicy = 'lobby',
        lobby = true,
        spawnOnStart = false,
        countdown = true,
        onDeath = 'none',
        hud = false,
        group = 'sumo',
        extensions = { economy = { rewards = serverConfig.Rewards.sumo } },
        options = {
            radioAnimation = false,
            musicEvent = 'PENNED_IN_START_MUSIC',
        },
        spawnPoints = startPositions(),
        scoreboard = function(_, player)
            local world = lib.ecs.worldOf(player)
            if not world then return nil end
            local fighter = world:find(ecsCore.Player, 'serverId', player)
            if fighter == nil or not world:has(fighter, sumo.Fighter) then return nil end

            local wins, color = world:read(fighter, sumo.Fighter, 'wins'), world:read(fighter, sumo.Fighter, 'color')
            return { text = lib.locale('sumo.hud_wins', wins), colour = COLORS[color].hudColour }
        end,
        playerVehicle = playerVehicle,
    })
end

register('sumo', false)
register('sumo_remix', true)
