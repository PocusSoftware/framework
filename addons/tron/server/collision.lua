local config = require('addons.tron.config.shared')
local serverConfig = require('addons.tron.config.server')

local TRON <const> = config.Tron
local SETTINGS <const> = serverConfig.Tron
local RADIUS <const> = SETTINGS.crashRadius
local CRASH_RADIUS_SQ <const> = SETTINGS.crashRadius * SETTINGS.crashRadius
local OWN_TRAIL_GRACE <const> = SETTINGS.ownTrailGrace
local TRAIL_HEIGHT <const> = TRON.trailHeight

local collision = {}

---@param fx number
---@param fy number
---@param fz number
---@param tx number
---@param ty number
---@param tz number
---@param ax number
---@param ay number
---@param az number
---@param bx number
---@param by number
---@param bz number
---@return boolean
local function hitsWall(fx, fy, fz, tx, ty, tz, ax, ay, az, bx, by, bz)
    local abx, aby = bx - ax, by - ay
    local ftx, fty = tx - fx, ty - fy
    local d1 = abx * (fy - ay) - aby * (fx - ax)
    local d2 = abx * (ty - ay) - aby * (tx - ax)
    local d3 = ftx * (ay - fy) - fty * (ax - fx)
    local d4 = ftx * (by - fy) - fty * (bx - fx)
    if d1 * d2 <= 0 and d3 * d4 <= 0 and d1 ~= d2 and d3 ~= d4 then
        -- A hop can start or finish mid-tick. Compare heights at the crossing.
        local riderZ = fz + (tz - fz) * (d1 / (d1 - d2))
        local wallZ = az + (bz - az) * (d3 / (d3 - d4))
        if riderZ >= wallZ - 1.0 and riderZ <= wallZ + TRAIL_HEIGHT then return true end
    end

    local apx, apy = tx - ax, ty - ay
    local lengthSq = abx * abx + aby * aby
    local t = 0
    if lengthSq > 0 then
        t = (apx * abx + apy * aby) / lengthSq
        if t < 0 then t = 0 elseif t > 1 then t = 1 end
    end
    local dx, dy = ax + abx * t - tx, ay + aby * t - ty
    local dz = tz - (az + (bz - az) * t)
    return dx * dx + dy * dy < CRASH_RADIUS_SQ and dz >= -1.0 and dz <= TRAIL_HEIGHT
end

---@param store TronTrailSegmentStore
---@param player integer
---@param pointIndex integer
---@param fx number
---@param fy number
---@param fz number
---@param tx number
---@param ty number
---@param tz number
---@return integer?
function collision.findHitTrail(store, player, pointIndex, fx, fy, fz, tx, ty, tz)
    local owners, points = store.ownerPlayer, store.pointIndex
    local axs, ays, azs, bxs, bys, bzs = store.ax, store.ay, store.az, store.bx, store.by, store.bz
    local ownLimit = pointIndex - OWN_TRAIL_GRACE

    -- Cull distant walls before doing the intersection and height tests.
    local left, right = math.min(fx, tx) - RADIUS, math.max(fx, tx) + RADIUS
    local bottom, top = math.min(fy, ty) - RADIUS, math.max(fy, ty) + RADIUS
    for i = 1, store.count do
        local owner = owners[i]
        local ax, bx, ay, by = axs[i], bxs[i], ays[i], bys[i]
        if (owner ~= player or points[i] <= ownLimit)
        and (ax >= left or bx >= left) and (ax <= right or bx <= right)
        and (ay >= bottom or by >= bottom) and (ay <= top or by <= top)
        and hitsWall(fx, fy, fz, tx, ty, tz, ax, ay, azs[i], bx, by, bzs[i]) then
            return owner
        end
    end
end

return collision
