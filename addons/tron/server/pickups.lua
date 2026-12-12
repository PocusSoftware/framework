local config = require('addons.tron.config.shared')
local tron = require('addons.tron.shared.components')
local riders = require('addons.tron.server.riders')

local core = lib.ecs.core

local TRON <const> = config.Tron
local POWERUPS <const> = TRON.powerups
local SPAWN_INTERVAL <const> = POWERUPS.interval * 1000
local PICKUP_RADIUS_SQ <const> = POWERUPS.pickupRadius * POWERUPS.pickupRadius

---@type EcsSystemSpec
local spawnPickups = {
    name = 'SpawnPickups',
    resources = { write = { tron.MatchClock } },
    reads = { tron.Pickup },
    writes = { tron.Pickup, core.Claimable },
    run = function(ctx)
        local clock = ctx.resource(tron.MatchClock)
        if not tron.inPlay(clock.phase) or ctx.now < clock.nextPickupAt then return end

        clock.nextPickupAt = ctx.now + SPAWN_INTERVAL
        local center = TRON.coords
        local radius = tron.zoneRadius(ctx.now, clock.suddenDeathStartedAt)
        local pickups = ctx.view(tron.Pickup) --[[@as TronPickupStore]]
        local active = pickups.count
        if radius < POWERUPS.spawnRadius then
            for i = 1, pickups.count do
                local dx, dy = pickups.x[i] - center.x, pickups.y[i] - center.y
                if dx * dx + dy * dy > radius * radius then
                    ctx.destroy(pickups.entity[i])
                    active -= 1
                end
            end
        end
        if active >= POWERUPS.max then return end

        local angle = math.random() * math.pi * 2
        local distance = math.sqrt(math.random()) * math.min(POWERUPS.spawnRadius, math.max(0, radius - POWERUPS.pickupRadius))
        local kinds = POWERUPS.kinds

        ctx.spawn({
            [tron.Pickup] = {
                kind = kinds[math.random(#kinds)],
                x = center.x + math.cos(angle) * distance,
                y = center.y + math.sin(angle) * distance,
                z = center.z + 0.5,
            },
            [core.Claimable] = {},
        })
    end,
}

---@type EcsSystemSpec
local collectPickups = {
    name = 'CollectPickups',
    after = { 'SpawnPickups' },
    query = riders.RACING,
    reads = { core.Position, tron.Pickup },
    writes = { core.Claimable },
    emits = { tron.PickupCollected },
    run = function(ctx)
        local positions, pickups = ctx.view(core.Position), ctx.view(tron.Pickup) --[[@as TronPickupStore]]

        for i = 1, ctx.count do
            local rider = ctx.entities[i]
            local p = positions.slot[rider]
            local x, y, z = positions.x[p], positions.y[p], positions.z[p]
            for j = 1, pickups.count do
                local pickup = pickups.entity[j]
                local dx, dy, dz = pickups.x[j] - x, pickups.y[j] - y, pickups.z[j] - z
                if dx * dx + dy * dy + dz * dz <= PICKUP_RADIUS_SQ and ctx.claim(pickup, rider) then
                    ctx.destroy(pickup)
                    ctx.emit(tron.PickupCollected, rider, pickups.kind[j])
                    break
                end
            end
        end
    end,
}

---@type EcsSystemSpec
local applyPowerups = {
    name = 'ApplyPowerups',
    phase = 'apply',
    reads = { core.Player },
    receives = { tron.PickupCollected },
    run = function(ctx)
        local collected = ctx.received(tron.PickupCollected)
        for i = 1, collected.count do
            local rider = collected.rider[i]
            local player = rider and ctx.read(rider, core.Player, 'serverId')
            if player then
                lib.emitClient(player, lib.CLIENT_EVENT.TRON_APPLY_POWERUP, { kind = collected.kind[i] })
            end
        end
    end,
}

return { spawnPickups, collectPickups, applyPowerups }
