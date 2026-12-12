local tron = require('addons.tron.shared.components')
local trailMath = require('addons.tron.shared.trails')
local collision = require('addons.tron.server.collision')

local core = lib.ecs.core
local findHitTrail = collision.findHitTrail
local nextPoint, addPoint = trailMath.nextPoint, trailMath.addPoint

local TRAIL_RIDERS <const> = {
    with = { tron.Rider, tron.TrailBuilder, tron.OnBike, core.Player, core.HasPed },
    without = { tron.Dying, tron.OutOfLives, tron.Protected },
}

---@type EcsSystemSpec
local detectTrailHits = {
    name = 'DetectTrailHits',
    query = TRAIL_RIDERS,
    reads = { core.Player, core.Position, tron.TrailSegment },
    writes = { tron.TrailBuilder },
    receives = { tron.ZoneLeft },
    emits = { tron.TrailHit },
    run = function(ctx)
        local store = ctx.view(tron.TrailBuilder) --[[@as TronTrailBuilderStore]]
        local players, positions = ctx.view(core.Player), ctx.view(core.Position)
        local segments = ctx.view(tron.TrailSegment) --[[@as TronTrailSegmentStore]]
        local left = ctx.received(tron.ZoneLeft)

        for i = 1, ctx.count do
            local rider = ctx.entities[i]
            local skip = false
            for j = 1, left.count do
                if left.rider[j] == rider then skip = true end
            end

            local slot = store.slot[rider]
            if not skip then
                local p = positions.slot[rider]
                local x, y, z = positions.x[p], positions.y[p], positions.z[p]
                -- Test every movement, independent of how often the trail gets a new point.
                if store.hasLastPoint[slot] then
                    local player = players.serverId[players.slot[rider]]
                    local owner = findHitTrail(segments, player, store.pointIndex[slot], store.lastBikeX[slot], store.lastBikeY[slot], store.lastBikeZ[slot], x, y, z)
                    if owner then
                        ctx.emit(tron.TrailHit, rider, owner)
                    end
                end
                store.lastBikeX[slot], store.lastBikeY[slot], store.lastBikeZ[slot] = x, y, z
            end
        end
    end,
}

---@type EcsSystemSpec
local extendTrails = {
    name = 'ExtendTrails',
    after = { 'DetectTrailHits' },
    query = TRAIL_RIDERS,
    reads = { core.Player, core.Position, core.Heading },
    writes = { tron.TrailBuilder, tron.TrailSegment, core.ChildOf },
    receives = { tron.ZoneLeft, tron.TrailHit },
    run = function(ctx)
        local store = ctx.view(tron.TrailBuilder) --[[@as TronTrailBuilderStore]]
        local players, positions, headings = ctx.view(core.Player), ctx.view(core.Position), ctx.view(core.Heading)
        local left, hits = ctx.received(tron.ZoneLeft), ctx.received(tron.TrailHit)

        for i = 1, ctx.count do
            local rider = ctx.entities[i]
            local skip = false
            for j = 1, left.count do
                if left.rider[j] == rider then skip = true end
            end
            for j = 1, hits.count do
                if hits.rider[j] == rider then skip = true end
            end

            local slot = store.slot[rider]
            local p = positions.slot[rider]
            local x, y, z = positions.x[p], positions.y[p], positions.z[p]
            local backX, backY = nextPoint(store, slot, x, y, z, headings.degrees[headings.slot[rider]])
            if not skip and backX then
                addPoint(ctx, rider, store, slot, players.serverId[players.slot[rider]], backX, backY --[[@as number]], z)
            end
        end
    end,
}

return { detectTrailHits, extendTrails, trailMath.removeOldSegments }
