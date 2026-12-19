local config = require('addons.tron.config.shared')
local tron = require('addons.tron.shared.components')

local core = lib.ecs.core
local sin, cos, rad, sqrt = math.sin, math.cos, math.rad, math.sqrt

local TRON <const> = config.Tron
local TRAIL_OFFSET <const> = TRON.trailOffset
local POINT_DISTANCE_SQ <const> = TRON.trailPointDistance * TRON.trailPointDistance
local TRAIL_POINTS <const> = TRON.trailPoints
local MAX_SEGMENTS <const> = TRAIL_POINTS - 1
local HALF_HEIGHT <const> = TRON.trailHeight * 0.5

local trails = {}

---@param x number
---@param y number
---@param heading number
---@return number backX
---@return number backY
function trails.backPoint(x, y, heading)
    local angle = rad(heading)
    return x + sin(angle) * TRAIL_OFFSET, y - cos(angle) * TRAIL_OFFSET
end

---@param store tron.TrailBuilder
---@param slot integer
---@param x number
---@param y number
---@param z number
---@param heading number
---@return number? backX
---@return number? backY
function trails.nextPoint(store, slot, x, y, z, heading)
    local backX, backY = trails.backPoint(x, y, heading)
    if store.hasLastPoint[slot] then
        local dx, dy, dz = backX - store.lastPointX[slot], backY - store.lastPointY[slot], z - store.lastPointZ[slot]
        if dx * dx + dy * dy + dz * dz < POINT_DISTANCE_SQ then
            return nil, nil
        end
    end
    return backX, backY
end

---@param pointIndex integer
---@return integer
function trails.oldestPoint(pointIndex)
    local oldest = pointIndex - TRAIL_POINTS + 1
    return oldest > 1 and oldest or 1
end

---@param ctx EcsContext
---@param rider EcsEntity
---@param store tron.TrailBuilder
---@param slot integer
---@param ownerPlayer integer
---@param backX number
---@param backY number
---@param z number
function trails.addPoint(ctx, rider, store, slot, ownerPlayer, backX, backY, z)
    local pointIndex = store.pointIndex[slot] + 1
    store.pointIndex[slot] = pointIndex
    if store.hasLastPoint[slot] then
        local ax, ay, az = store.lastPointX[slot], store.lastPointY[slot], store.lastPointZ[slot]
        local sx, sy, sz = backX - ax, backY - ay, z - az
        ctx.spawn({
            [tron.TrailSegment] = {
                ownerPlayer = ownerPlayer,
                pointIndex = pointIndex,
                ax = ax,
                ay = ay,
                az = az,
                bx = backX,
                by = backY,
                bz = z,
                cx = (ax + backX) * 0.5,
                cy = (ay + backY) * 0.5,
                cz = (az + z) * 0.5 + HALF_HEIGHT,
                radius = sqrt(sx * sx + sy * sy + sz * sz) * 0.5 + HALF_HEIGHT,
            },
            [core.ChildOf] = { parent = rider },
        })
    end
    store.lastPointX[slot], store.lastPointY[slot], store.lastPointZ[slot] = backX, backY, z
    store.hasLastPoint[slot] = true
end

---@type EcsSystemSpec
trails.removeOldSegments = {
    name = 'RemoveOldSegments',
    query = { with = { tron.TrailSegment, core.ChildOf } },
    reads = { tron.TrailSegment, core.ChildOf, tron.TrailBuilder },
    run = function(ctx)
        local segments = ctx.view(tron.TrailSegment)
        local parents = ctx.view(core.ChildOf)
        local builders = ctx.view(tron.TrailBuilder)
        local entities, count in ctx
        local pointIndex, slot in segments
        local parent, parentSlot = parents.parent, parents.slot
        local latest, riderSlot = builders.pointIndex, builders.slot

        for i = 1, count do
            local segment = entities[i]
            local rider = parent[parentSlot[segment]]
            local owner = rider and riderSlot[rider]
            if owner and pointIndex[slot[segment]] <= latest[owner] - MAX_SEGMENTS then
                ctx.destroy(segment)
            end
        end
    end,
}

---@type EcsSystemSpec
trails.endProtection = {
    name = 'EndProtection',
    query = { with = { tron.Protected } },
    writes = { tron.Protected },
    run = function(ctx)
        local store = ctx.view(tron.Protected)
        for i = 1, ctx.count do
            local rider = ctx.entities[i]
            if ctx.now >= store.endsAt[store.slot[rider]] then
                ctx.remove(rider, tron.Protected)
            end
        end
    end,
}

return trails
