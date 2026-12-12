local config = require('addons.sumo.config.shared')
local sumo = require('addons.sumo.shared.components')

local ecsCore = lib.ecs.core

local SUMO <const> = config.Sumo
local COLORS <const> = SUMO.colors
local SUDDEN_DEATH <const> = SUMO.suddenDeath
local SHRINK_TIME <const> = SUDDEN_DEATH.shrinkTime * 1000
local FALL_HEIGHT <const> = SUMO.center.z - SUMO.fallDepth
local CENTER_X <const>, CENTER_Y <const> = SUMO.center.x, SUMO.center.y

local SetVehicleCustomPrimaryColour = SetVehicleCustomPrimaryColour
local SetVehicleCustomSecondaryColour = SetVehicleCustomSecondaryColour

---@type EcsSystemSpec
local detectRingExits = {
    name = 'DetectRingExits',
    query = { with = { sumo.Fighter, sumo.Ready, ecsCore.Player, ecsCore.HasPed } },
    reads = { ecsCore.Position },
    resources = { read = { sumo.Match } },
    emits = { sumo.RingLeft },
    run = function(ctx)
        if ctx.count == 0 then return end

        local startedAt = ctx.resource(sumo.Match).zoneStartedAt
        local positions = ctx.view(ecsCore.Position)
        local slots, heights = positions.slot, positions.z
        if startedAt == 0 then
            for i = 1, ctx.count do
                local fighter = ctx.entities[i]
                if heights[slots[fighter]] < FALL_HEIGHT then
                    ctx.emit(sumo.RingLeft, fighter)
                end
            end
            return
        end

        local progress = math.min((ctx.now - startedAt) / SHRINK_TIME, 1.0)
        local radius = SUDDEN_DEATH.startRadius + (SUDDEN_DEATH.endRadius - SUDDEN_DEATH.startRadius) * progress
        local radiusSq = radius * radius
        for i = 1, ctx.count do
            local fighter = ctx.entities[i]
            local p = slots[fighter]
            local dx, dy = positions.x[p] - CENTER_X, positions.y[p] - CENTER_Y
            if heights[p] < FALL_HEIGHT or dx * dx + dy * dy > radiusSq then
                ctx.emit(sumo.RingLeft, fighter)
            end
        end
    end,
}

---@type EcsSystemSpec
local addFighters = {
    name = 'AddFighters',
    receives = { ecsCore.PlayerJoined },
    query = { with = { sumo.Fighter, ecsCore.Player } },
    writes = { sumo.Fighter, sumo.Alive },
    run = function(ctx)
        local joined = ctx.received(ecsCore.PlayerJoined)
        if joined.count == 0 then return end

        local store = ctx.view(sumo.Fighter) --[[@as SumoFighterStore]]
        local used = {}
        for i = 1, ctx.count do
            used[store.color[store.slot[ctx.entities[i]]]] = true
        end

        for i = 1, joined.count do
            local entity = joined.entity[i]
            if entity and not ctx.has(entity, sumo.Fighter) then
                local color = 1
                for candidate = 1, #COLORS do
                    if not used[candidate] then
                        color = candidate
                        break
                    end
                end
                used[color] = true
                ctx.add(entity, sumo.Fighter, { color = color })
                ctx.add(entity, sumo.Alive)
            end
        end
    end,
}

---@type EcsSystemSpec
local markFightersReady = {
    name = 'MarkFightersReady',
    receives = { ecsCore.PlayerSpawned },
    writes = { sumo.Ready },
    run = function(ctx)
        local spawned = ctx.received(ecsCore.PlayerSpawned)
        for i = 1, spawned.count do
            local fighter = spawned.entity[i]
            if fighter and ctx.has(fighter, sumo.Alive) and not ctx.has(fighter, sumo.Ready) then
                ctx.add(fighter, sumo.Ready)
            end
        end
    end,
}

---@type EcsSystemSpec
local paintVehicles = {
    name = 'PaintVehicles',
    phase = 'write',
    receives = { ecsCore.VehicleSpawned },
    reads = { sumo.Fighter, ecsCore.Player },
    run = function(ctx)
        local spawned = ctx.received(ecsCore.VehicleSpawned)
        for i = 1, spawned.count do
            local owner = spawned.owner[i]
            local fighter = owner ~= 0 and ctx.find(ecsCore.Player, 'serverId', owner)
            local color = fighter and ctx.read(fighter, sumo.Fighter, 'color')
            if color then
                local r, g, b = table.unpack(COLORS[color].rgb)
                SetVehicleCustomPrimaryColour(spawned.handle[i], r, g, b)
                SetVehicleCustomSecondaryColour(spawned.handle[i], r, g, b)
            end
        end
    end,
}

return {
    detectRingExits = detectRingExits,
    addFighters = addFighters,
    markFightersReady = markFightersReady,
    paintVehicles = paintVehicles,
}
