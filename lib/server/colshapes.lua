local CreateColshapeSphere = CreateColshapeSphere
local DeleteColshape = DeleteColshape
local AddEventHandler = AddEventHandler

local elib = _G.elib

---@class ColshapeSphereProperties
---@field coords vector3|vector4
---@field radius number
---@field onEnter? fun(entity: number)
---@field onExit? fun(entity: number)

---@class CColshape : ColshapeSphereProperties
---@field id integer
---@field remove fun()

---@type table<integer, CColshape>
local colshapes = {}

local function removeColshape(self)
    colshapes[self.id] = nil
    DeleteColshape(self.id)
end

AddEventHandler('onColshapeEnter', function(entity, shapeId)
    local shape = colshapes[shapeId]
    if shape?.onEnter then shape.onEnter(entity) end
end)

AddEventHandler('onColshapeExit', function(entity, shapeId)
    local shape = colshapes[shapeId]
    if shape?.onExit then shape.onExit(entity) end
end)

elib.colshapes = {}

---@param data ColshapeSphereProperties
---@return CColshape
function elib.colshapes.newSphere(data)
    local coords = data.coords

    ---@class CColshape
    local shape = data
    shape.id = CreateColshapeSphere(coords.x, coords.y, coords.z, data.radius)
    shape.remove = removeColshape

    colshapes[shape.id] = shape
    return shape
end
