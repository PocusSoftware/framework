local Config = require('addons.tron.config.shared')

local TRAIL_POINTS <const> = Config.Tron.trailPoints

---@class TronTrail
---@field [integer] vector3
---@field start integer

local trailWindow = {}

---@return TronTrail
function trailWindow.new()
    return { start = 1 }
end

---@param trail TronTrail
---@param point vector3
function trailWindow.push(trail, point)
    local last = #trail + 1
    trail[last] = point

    local start = trail.start
    if last - start < TRAIL_POINTS then
        return
    end

    start += 1
    if start > TRAIL_POINTS then
        table.move(trail, start, last, 1)
        for i = last - start + 2, last do
            trail[i] = nil
        end
        start = 1
    end
    trail.start = start
end

---@param trail TronTrail
---@return integer
function trailWindow.count(trail)
    return #trail - trail.start + 1
end

return trailWindow
