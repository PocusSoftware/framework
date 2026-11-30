local config = require('addons.carfootball.config.shared')

local FIELD <const> = config.CarFootball
local HEADING <const> = math.rad(FIELD.center.w)
---@type vector2 GTA headings turn counter-clockwise from north, a heading faces (-sin, cos)
local FORWARD <const> = vec2(-math.sin(HEADING), math.cos(HEADING))
local RIGHT <const> = vec2(math.cos(HEADING), math.sin(HEADING))
local HALF_LENGTH <const> = FIELD.fieldLength / 2
local HALF_GOAL <const> = FIELD.goalWidth / 2

---@param position vector3
---@return number along, number side, number height
local function toField(position)
    local offset = position.xy - FIELD.center.xy
    return dot(offset, FORWARD), dot(offset, RIGHT), position.z - FIELD.center.z
end

---@param along number
---@param side number
---@param height number
---@return vector3
local function toWorld(along, side, height)
    local point = FIELD.center.xy + FORWARD * along + RIGHT * side
    return vec3(point.x, point.y, FIELD.center.z + height)
end

---@param x number
---@param y number
---@param z number
---@return 'a' | 'b' | nil
local function goalAt(x, y, z)
    local offsetX, offsetY = x - FIELD.center.x, y - FIELD.center.y
    local along = offsetX * FORWARD.x + offsetY * FORWARD.y
    local side = offsetX * RIGHT.x + offsetY * RIGHT.y
    if math.abs(side) > HALF_GOAL or z - FIELD.center.z > FIELD.goalHeight or math.abs(along) <= HALF_LENGTH then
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
