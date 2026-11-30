local config = require('addons.tron.config.shared')
local serverConfig = require('addons.tron.config.server')

local TRON <const> = config.Tron
local SETTINGS <const> = serverConfig.Tron
local CRASH_RADIUS_SQ <const> = SETTINGS.crashRadius * SETTINGS.crashRadius
local OWN_TRAIL_GRACE <const> = SETTINGS.ownTrailGrace
local TRAIL_HEIGHT <const> = TRON.trailHeight

local collision = {}

---@param fx number
---@param fy number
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
local function hitsWall(fx, fy, tx, ty, tz, ax, ay, az, bx, by, bz)
    local bottom, top
    if az < bz then
        bottom, top = az - 1.0, bz + TRAIL_HEIGHT
    else
        bottom, top = bz - 1.0, az + TRAIL_HEIGHT
    end
    if tz < bottom or tz > top then
        return false
    end

    local abx, aby = bx - ax, by - ay
    local ftx, fty = tx - fx, ty - fy
    local d1 = abx * (fy - ay) - aby * (fx - ax)
    local d2 = abx * (ty - ay) - aby * (tx - ax)
    local d3 = ftx * (ay - fy) - fty * (ax - fx)
    local d4 = ftx * (by - fy) - fty * (bx - fx)
    if (d1 > 0) ~= (d2 > 0) and (d3 > 0) ~= (d4 > 0) then
        return true
    end

    local apx, apy = tx - ax, ty - ay
    local lengthSq = abx * abx + aby * aby
    local t = 0
    if lengthSq > 0 then
        t = (apx * abx + apy * aby) / lengthSq
        if t < 0 then t = 0 elseif t > 1 then t = 1 end
    end
    local dx, dy = ax + abx * t - tx, ay + aby * t - ty
    return dx * dx + dy * dy < CRASH_RADIUS_SQ
end

---@param store TronTrailSegmentStore
---@param player integer
---@param pointIndex integer
---@param fx number
---@param fy number
---@param tx number
---@param ty number
---@param tz number
---@return integer?
function collision.findHitTrail(store, player, pointIndex, fx, fy, tx, ty, tz)
    local owners, points = store.ownerPlayer, store.pointIndex
    local axs, ays, azs, bxs, bys, bzs = store.ax, store.ay, store.az, store.bx, store.by, store.bz
    local ownLimit = pointIndex - OWN_TRAIL_GRACE

    for i = 1, store.count do
        local owner = owners[i]
        if (owner ~= player or points[i] <= ownLimit) and hitsWall(fx, fy, tx, ty, tz, axs[i], ays[i], azs[i], bxs[i], bys[i], bzs[i]) then
            return owner
        end
    end
end

return collision
