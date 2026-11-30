local Config = require('addons.tron.config.shared')
local tron = require('addons.tron.shared.components')
local trailMath = require('addons.tron.shared.trails')

local core = lib.ecs.core
local nextPoint, addPoint, oldestPoint, backPoint = trailMath.nextPoint, trailMath.addPoint, trailMath.oldestPoint, trailMath.backPoint

local TRON <const> = Config.Tron
local COLORS <const> = TRON.colors
local TRAIL_HEIGHT <const> = TRON.trailHeight
local FADE_POINTS <const> = TRON.trailFadePoints
local VANISH_TIME <const> = TRON.trailVanishTime * 1000
local TAIL_MIN <const> = 0.25
local WALL_ALPHA <const> = 60
local EDGE_THICKNESS <const> = 0.04
local SAMPLE_INTERVAL <const> = 50
local DETAIL_DISTANCE_SQ <const> = TRON.trailDetailDistance * TRON.trailDetailDistance
local HALF_HEIGHT <const> = TRAIL_HEIGHT * 0.5
local CULL_MARGIN <const> = math.rad(5.0)
local HALF_PI <const> = math.pi * 0.5
local ROTATION_ORDER <const> = 2
local FADE_SCALE <const> = (1.0 - TAIL_MIN) / FADE_POINTS

local DrawPoly, DrawLine = DrawPoly, DrawLine
local GetFinalRenderedCamCoord, GetFinalRenderedCamRot = GetFinalRenderedCamCoord, GetFinalRenderedCamRot
local GetFinalRenderedCamFov, GetAspectRatio = GetFinalRenderedCamFov, GetAspectRatio
local floor, min, sqrt = math.floor, math.min, math.sqrt
local sin, cos, tan, atan, rad = math.sin, math.cos, math.tan, math.atan, math.rad

local camX, camY, camZ = 0.0, 0.0, 0.0
local camFx, camFy, camFz = 0.0, 1.0, 0.0
local coneCos, coneSin = 0.0, 1.0
local drawStamp = 0

---@type table<EcsEntity, integer>
local riderStamp = {}
---@type table<EcsEntity, integer>
local riderOldest = {}
---@type table<EcsEntity, integer>
local riderR = {}
---@type table<EcsEntity, integer>
local riderG = {}
---@type table<EcsEntity, integer>
local riderB = {}

local trails = {}

---@param position integer
---@return number
function trails.tailFade(position)
    return TAIL_MIN + (1.0 - TAIL_MIN) * min(position / FADE_POINTS, 1.0)
end

local function updateCamera()
    local coords = GetFinalRenderedCamCoord()
    local rotation = GetFinalRenderedCamRot(ROTATION_ORDER)
    local pitch, yaw = rad(rotation.x), rad(rotation.z)
    local pitchCos = cos(pitch)
    camX, camY, camZ = coords.x, coords.y, coords.z
    camFx, camFy, camFz = -sin(yaw) * pitchCos, cos(yaw) * pitchCos, sin(pitch)

    local aspect = GetAspectRatio(false)
    local half = atan(tan(rad(GetFinalRenderedCamFov()) * 0.5) * sqrt(1.0 + aspect * aspect)) + CULL_MARGIN
    if half > HALF_PI then half = HALF_PI end
    coneCos, coneSin = cos(half), sin(half)
end

---@param cx number
---@param cy number
---@param cz number
---@param radius number
---@return number? distanceSq nil when outside the camera cone
local function visibleDistanceSq(cx, cy, cz, radius)
    local mx, my, mz = cx - camX, cy - camY, cz - camZ
    local along = mx * camFx + my * camFy + mz * camFz
    local distanceSq = mx * mx + my * my + mz * mz
    local aside = distanceSq - along * along
    if aside < 0 then aside = 0 end
    if sqrt(aside) * coneCos - along * coneSin > radius then return nil end
    return distanceSq
end

---@param ax number
---@param ay number
---@param az number
---@param bx number
---@param by number
---@param bz number
---@param r integer
---@param g integer
---@param bl integer
---@param fade number
---@param distanceSq number
local function drawWall(ax, ay, az, bx, by, bz, r, g, bl, fade, distanceSq)
    local wallAlpha = floor(WALL_ALPHA * fade)
    local edgeAlpha = floor(255 * fade)
    local atz, btz = az + TRAIL_HEIGHT, bz + TRAIL_HEIGHT

    DrawPoly(ax, ay, az, bx, by, bz, bx, by, btz, r, g, bl, wallAlpha)
    DrawPoly(bx, by, btz, ax, ay, atz, ax, ay, az, r, g, bl, wallAlpha)
    DrawPoly(bx, by, btz, bx, by, bz, ax, ay, az, r, g, bl, wallAlpha)
    DrawPoly(ax, ay, az, ax, ay, atz, bx, by, btz, r, g, bl, wallAlpha)
    DrawLine(ax, ay, atz, bx, by, btz, r, g, bl, edgeAlpha)
    if distanceSq < DETAIL_DISTANCE_SQ then
        DrawLine(ax, ay, atz - EDGE_THICKNESS, bx, by, btz - EDGE_THICKNESS, r, g, bl, edgeAlpha)
    end
    DrawLine(ax, ay, az, bx, by, bz, r, g, bl, floor(120 * fade))
end

---@type EcsSystemSpec
trails.recordTrailPoints = {
    name = 'RecordTrailPoints',
    interval = SAMPLE_INTERVAL,
    query = { with = { tron.Rider, tron.TrailBuilder, tron.OnBike, core.Player, core.HasPed }, without = { tron.Protected } },
    reads = { core.Player, core.Position, core.Heading },
    writes = { tron.TrailBuilder, tron.TrailSegment, core.ChildOf },
    resources = { read = { tron.MatchClock } },
    run = function(ctx)
        if not tron.inPlay(ctx.resource(tron.MatchClock).phase) then return end

        local store = ctx.view(tron.TrailBuilder) --[[@as TronTrailBuilderStore]]
        local players, positions, headings = ctx.view(core.Player), ctx.view(core.Position), ctx.view(core.Heading)
        for i = 1, ctx.count do
            local rider = ctx.entities[i]
            local slot = store.slot[rider]
            local p = positions.slot[rider]
            local z = positions.z[p]
            local backX, backY = nextPoint(store, slot, positions.x[p], positions.y[p], z, headings.degrees[headings.slot[rider]])
            if backX then
                addPoint(ctx, rider, store, slot, players.serverId[players.slot[rider]], backX, backY --[[@as number]], z)
            end
        end
    end,
}

---@type EcsSystemSpec
trails.removeVanishedSegments = {
    name = 'RemoveVanishedSegments',
    query = { with = { tron.TrailSegment, tron.Vanishing } },
    reads = { tron.Vanishing },
    run = function(ctx)
        local vanishing = ctx.view(tron.Vanishing) --[[@as TronVanishingStore]]
        for i = 1, ctx.count do
            local segment = ctx.entities[i]
            if ctx.now - vanishing.vanishStartedAt[vanishing.slot[segment]] >= VANISH_TIME then
                ctx.destroy(segment)
            end
        end
    end,
}

---@type EcsSystemSpec
trails.drawTrails = {
    name = 'DrawTrails',
    phase = 'write',
    query = { with = { tron.TrailSegment } },
    reads = { tron.TrailSegment, tron.Vanishing, core.ChildOf, tron.Rider, tron.TrailBuilder, core.Position, core.Heading },
    run = function(ctx)
        updateCamera()
        drawStamp += 1
        local stamp = drawStamp

        local segments = ctx.view(tron.TrailSegment) --[[@as TronTrailSegmentStore]]
        local vanishing = ctx.view(tron.Vanishing) --[[@as TronVanishingStore]]
        local parents = ctx.view(core.ChildOf)
        local riders = ctx.view(tron.Rider) --[[@as TronRiderStore]]
        local store = ctx.view(tron.TrailBuilder) --[[@as TronTrailBuilderStore]]
        local positions, headings = ctx.view(core.Position), ctx.view(core.Heading)
        local riderSlots, builderEntities, pointIndexes = riders.slot, store.entity, store.pointIndex

        for i = 1, store.count do
            local rider = builderEntities[i]
            local riderSlot = riderSlots[rider]
            if riderSlot then
                local rgb = COLORS[riders.color[riderSlot]].rgb
                local pointIndex = pointIndexes[i]
                local oldest = oldestPoint(pointIndex)
                riderStamp[rider] = stamp
                riderOldest[rider] = oldest
                riderR[rider], riderG[rider], riderB[rider] = rgb[1], rgb[2], rgb[3]

                local p = positions.slot[rider]
                if store.hasLastPoint[i] and p and ctx.has(rider, tron.OnBike) and ctx.has(rider, core.HasPed) then
                    local z = positions.z[p]
                    local backX, backY = backPoint(positions.x[p], positions.y[p], headings.degrees[headings.slot[rider]])
                    local ax, ay, az = store.lastPointX[i], store.lastPointY[i], store.lastPointZ[i]
                    local sx, sy, sz = backX - ax, backY - ay, z - az
                    local distanceSq = visibleDistanceSq((ax + backX) * 0.5, (ay + backY) * 0.5, (az + z) * 0.5 + HALF_HEIGHT, sqrt(sx * sx + sy * sy + sz * sz) * 0.5 + HALF_HEIGHT)
                    if distanceSq then
                        local position = pointIndex - oldest + 1
                        local fade = position >= FADE_POINTS and 1.0 or TAIL_MIN + position * FADE_SCALE
                        drawWall(ax, ay, az, backX, backY, z, rgb[1], rgb[2], rgb[3], fade, distanceSq)
                    end
                end
            end
        end

        local entities = ctx.entities
        local segmentSlots, vanishingSlots, parentSlots, parentOf = segments.slot, vanishing.slot, parents.slot, parents.parent
        local axs, ays, azs, bxs, bys, bzs = segments.ax, segments.ay, segments.az, segments.bx, segments.by, segments.bz
        local cxs, cys, czs, radii, pointIndexOf = segments.cx, segments.cy, segments.cz, segments.radius, segments.pointIndex
        local now = ctx.now

        for i = 1, ctx.count do
            local segment = entities[i]
            local s = segmentSlots[segment]
            local mx, my, mz = cxs[s] - camX, cys[s] - camY, czs[s] - camZ
            local along = mx * camFx + my * camFy + mz * camFz
            local distanceSq = mx * mx + my * my + mz * mz
            local aside = distanceSq - along * along
            if aside < 0 then aside = 0 end
            if sqrt(aside) * coneCos - along * coneSin <= radii[s] then
                local v = vanishingSlots[segment]
                if v then
                    local left = 1.0 - (now - vanishing.vanishStartedAt[v]) / VANISH_TIME
                    if left > 0.0 then
                        drawWall(axs[s], ays[s], azs[s], bxs[s], bys[s], bzs[s], vanishing.r[v], vanishing.g[v], vanishing.b[v], vanishing.startOpacity[v] * left, distanceSq)
                    end
                else
                    local parentSlot = parentSlots[segment]
                    local parent = parentSlot and parentOf[parentSlot]
                    if parent and riderStamp[parent] == stamp then
                        local position = pointIndexOf[s] - riderOldest[parent]
                        local fade = position >= FADE_POINTS and 1.0 or TAIL_MIN + position * FADE_SCALE
                        drawWall(axs[s], ays[s], azs[s], bxs[s], bys[s], bzs[s], riderR[parent], riderG[parent], riderB[parent], fade, distanceSq)
                    end
                end
            end
        end
    end,
}

return trails
