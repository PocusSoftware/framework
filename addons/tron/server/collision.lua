local config = require('addons.tron.config.shared')
local serverConfig = require('addons.tron.config.server')

local TRON <const> = config.Tron
local SETTINGS <const> = serverConfig.Tron
local CRASH_RADIUS <const> = SETTINGS.crashRadius
local OWN_TRAIL_GRACE <const> = SETTINGS.ownTrailGrace
local TRAIL_HEIGHT <const> = TRON.trailHeight

local collision = {}

---@param p vector3
---@param q vector3
---@param r vector3
---@return number
local function side(p, q, r)
    return (q.x - p.x) * (r.y - p.y) - (q.y - p.y) * (r.x - p.x)
end

---@param a vector3
---@param b vector3
---@param c vector3
---@param d vector3
---@return boolean
local function segmentsCross(a, b, c, d)
    local d1, d2 = side(c, d, a), side(c, d, b)
    local d3, d4 = side(a, b, c), side(a, b, d)
    return (d1 > 0) ~= (d2 > 0) and (d3 > 0) ~= (d4 > 0)
end

---@param p vector3
---@param a vector3
---@param b vector3
---@return number
local function distanceToSegment(p, a, b)
    local ab = (b - a).xy
    local ap = (p - a).xy
    local lengthSq = ab.x * ab.x + ab.y * ab.y
    local t = lengthSq > 0 and math.max(0, math.min(1, (ap.x * ab.x + ap.y * ab.y) / lengthSq)) or 0
    return #((a.xy + ab * t) - p.xy)
end

---@param from vector3
---@param to vector3
---@param a vector3
---@param b vector3
---@return boolean
local function hitsWall(from, to, a, b)
    local bottom = math.min(a.z, b.z) - 1.0
    local top = math.max(a.z, b.z) + TRAIL_HEIGHT
    if to.z < bottom or to.z > top then
        return false
    end

    return segmentsCross(from, to, a, b) or distanceToSegment(to, a, b) < CRASH_RADIUS
end

---@param tron TronGame
---@param player integer
---@param from vector3
---@param to vector3
---@return integer?
function collision.findHitTrail(tron, player, from, to)
    for owner, rider in pairs(tron.riders) do
        local trail = rider.trail
        local last = owner == player and #trail - OWN_TRAIL_GRACE or #trail
        for i = trail.start + 1, last do
            if hitsWall(from, to, trail[i - 1], trail[i]) then
                return owner
            end
        end
    end
end

return collision
