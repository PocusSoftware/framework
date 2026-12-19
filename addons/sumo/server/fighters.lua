local rules = require('addons.sumo.shared.rules')
local config = require('addons.sumo.config.shared')
local sumo = require('addons.sumo.shared.components')

local ecsCore = lib.ecs.core

local SUMO <const> = config.Sumo
local COLORS <const> = SUMO.colors
local FALL_HEIGHT <const> = SUMO.center.z - SUMO.fallDepth

local SetVehicleCustomPrimaryColour = SetVehicleCustomPrimaryColour
local SetVehicleCustomSecondaryColour = SetVehicleCustomSecondaryColour

---@type EcsSystemSpec
local pickVehicle = {
    name = 'PickVehicle',
    receives = { sumo.VehiclePicked },
    resources = { read = { sumo.Match } },
    writes = { sumo.Fighter },
    run = function(ctx)
        local phase = ctx.resource(sumo.Match).phase
        if not rules.canPick(phase) then return end
        local picks = ctx.received(sumo.VehiclePicked)
        for i = 1, picks.count do
            local fighter = picks.fighter[i]
            if fighter and ctx.has(fighter, sumo.Fighter) then
                local index = ctx.read(fighter, sumo.Fighter, 'vehicle')
                ctx.set(fighter, sumo.Fighter, 'vehicle', (index - 1 + picks.step[i]) % #SUMO.vehicles + 1)
            end
        end
    end,
}

---@type EcsSystemSpec
local detectRingExits = {
    name = 'DetectRingExits',
    query = { with = { sumo.Fighter, sumo.Ready, ecsCore.Player, ecsCore.HasPed } },
    reads = { ecsCore.Position },
    resources = { write = { sumo.Match } },
    emits = { sumo.RingLeft },
    run = function(ctx)
        local entities, count in ctx
        local match = ctx.resource(sumo.Match)
        if match.phase == sumo.Phase.intermission or match.phase == sumo.Phase.finished then return end

        ---@type SumoZone?
        local zone
        if match.phase == sumo.Phase.suddenDeath then
            zone = { x = 0, y = 0, radius = rules.domeRadius(match, ctx.now) }
        elseif match.checkpoint > 0 and ctx.now >= match.checkpointAt then
            -- Sample everyone against the same expiring circle, then allow free travel again.
            local index = match.checkpoint
            zone = SUMO.checkpoints[index]
            local more = index < #SUMO.checkpoints
            ctx.setResource(sumo.Match, 'checkpoint', more and index + 1 or 0)
            ctx.setResource(sumo.Match, 'checkpointAt', more and match.checkpointAt + SUMO.checkpointSeconds * 1000 or 0)
        end

        local positions = ctx.view(ecsCore.Position)
        local slot, z in positions
        local x, y in positions
        for i = 1, count do
            local fighter = entities[i]
            local p = slot[fighter]
            if z[p] < FALL_HEIGHT or (zone and not rules.inside(zone, x[p], y[p])) then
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

        local fighters = ctx.view(sumo.Fighter)
        local entities, count in ctx
        local color, slot in fighters
        ---@type table<integer, boolean>
        local used = {}
        for i = 1, count do
            local fighter = entities[i]
            used[color[slot[fighter]]] = true
        end

        for i = 1, joined.count do
            local entity = joined.entity[i]
            if entity and not ctx.has(entity, sumo.Fighter) then
                local chosen = 1
                for candidate = 1, #COLORS do
                    if not used[candidate] then
                        chosen = candidate
                        break
                    end
                end
                used[chosen] = true
                ctx.add(entity, sumo.Fighter, { color = chosen })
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
    pickVehicle = pickVehicle,
    detectRingExits = detectRingExits,
    addFighters = addFighters,
    markFightersReady = markFightersReady,
    paintVehicles = paintVehicles,
}
