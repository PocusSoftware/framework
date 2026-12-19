local SUMO = require('addons.sumo.config.shared').Sumo
local sumo = require('addons.sumo.shared.components')

---@class SumoLayout
---@field name string
---@field barriers number[][]

---@alias SumoZone {x: number, y: number, radius: number}

local rules = {}

function rules.canPick(phase)
    return phase == sumo.Phase.waiting or phase == sumo.Phase.intermission
end

---@param match sumo.Match
---@return SumoLayout
function rules.layout(match)
    local round = match.round + (rules.canPick(match.phase) and 1 or 0)
    return SUMO.layouts[(match.firstLayout + round - 2) % #SUMO.layouts + 1]
end

function rules.domeRadius(match, now)
    local dome = SUMO.suddenDeath
    local progress = math.max(0, math.min((now - match.zoneStartedAt) / (dome.shrinkTime * 1000), 1.0))
    local start = match.remix and SUMO.checkpoints[#SUMO.checkpoints].radius or dome.startRadius
    local finish = match.remix and dome.remixEndRadius or dome.endRadius
    return start + (finish - start) * progress
end

---@param zone SumoZone
---@param x number
---@param y number
function rules.inside(zone, x, y)
    local dx = x - (SUMO.center.x + zone.x)
    local dy = y - (SUMO.center.y + zone.y)
    return dx * dx + dy * dy <= zone.radius * zone.radius
end

return rules
