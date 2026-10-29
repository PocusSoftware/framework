--- Field geometry for the rocket league mode, shared so the server checks goals on the same
--- field the clients draw and bounce the ball on.

local Config = require('shared.config')

local FIELD <const> = Config.RocketLeague
local HEADING <const> = math.rad(FIELD.center.w)
-- GTA headings turn counter-clockwise from north, a heading faces (-sin, cos).
local FORWARD <const> = vec2(-math.sin(HEADING), math.cos(HEADING))
local RIGHT <const> = vec2(math.cos(HEADING), math.sin(HEADING))
local HALF_LENGTH <const> = FIELD.fieldLength / 2
local HALF_GOAL <const> = FIELD.goalWidth / 2

--- A world position in field coordinates: metres along the length (team b's goal is positive),
--- metres to the right and metres above the field.
---@param position vector3
---@return number along, number side, number height
local function toField(position)
    local offset = position.xy - FIELD.center.xy
    return offset.x * FORWARD.x + offset.y * FORWARD.y, offset.x * RIGHT.x + offset.y * RIGHT.y, position.z - FIELD.center.z
end

--- A field position as world coordinates.
---@param along number
---@param side number
---@param height number
---@return vector3
local function toWorld(along, side, height)
    local point = FIELD.center.xy + FORWARD * along + RIGHT * side
    return vec3(point.x, point.y, FIELD.center.z + height)
end

--- The team whose goal the position is in, nil outside both goals.
---@param position vector3
---@return 'a' | 'b' | nil
local function goalAt(position)
    local along, side, height = toField(position)
    if math.abs(side) > HALF_GOAL or height > FIELD.goalHeight or math.abs(along) <= HALF_LENGTH then
        return nil
    end
    return along < 0 and 'a' or 'b'
end

return {
    FORWARD = FORWARD,
    RIGHT = RIGHT,
    HALF_LENGTH = HALF_LENGTH,
    HALF_GOAL = HALF_GOAL,
    toField = toField,
    toWorld = toWorld,
    goalAt = goalAt,
}
