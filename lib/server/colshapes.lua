local CreateColshapeSphere = CreateColshapeSphere
local CreateColshapeCylinder = CreateColshapeCylinder
local CreateColshapeRectangle = CreateColshapeRectangle
local SetColshapeDimension = SetColshapeDimension
local DeleteColshape = DeleteColshape
local AddEventHandler = AddEventHandler

local lib = _G.lib

---@class ColshapeProperties
---@field coords vector3|vector4
---@field bucket integer? Routing bucket the shape lives in, only entities in it trigger it. nil keeps the native default.
---@field onEnter? fun(entity: number)
---@field onExit? fun(entity: number)

---@class ColshapeSphereProperties : ColshapeProperties
---@field radius number

---@class ColshapeCylinderProperties : ColshapeProperties
---@field radius number
---@field height number

---@class ColshapeRectangleProperties : ColshapeProperties
---@field width number
---@field depth number
---@field heading number? degrees, defaults to `coords.w` or 0

---@class CColshape : ColshapeProperties
---@field id integer
---@field remove fun(self: CColshape)
---@field setBucket fun(self: CColshape, bucket: integer)

---@type table<integer, CColshape>
local colshapes = {}

---@param self CColshape
local function removeColshape(self)
    colshapes[self.id] = nil
    DeleteColshape(self.id)
end

--- Moves the shape to another routing bucket. Entities in other buckets never trigger it.
---@param self CColshape
---@param bucket integer
local function setBucket(self, bucket)
    self.bucket = bucket
    SetColshapeDimension(self.id, bucket)
end

AddEventHandler('onColshapeEnter', function(entity, shapeId)
    local shape = colshapes[shapeId]
    if shape?.onEnter then shape.onEnter(entity) end
end)

AddEventHandler('onColshapeExit', function(entity, shapeId)
    local shape = colshapes[shapeId]
    if shape?.onExit then shape.onExit(entity) end
end)

---@param shape CColshape
---@param id integer
---@return CColshape
local function register(shape, id)
    shape.id = id
    shape.remove = removeColshape
    shape.setBucket = setBucket
    if shape.bucket then
        setBucket(shape, shape.bucket)
    end

    colshapes[id] = shape
    return shape
end

lib.colshapes = {}

---@param data ColshapeSphereProperties
---@return CColshape
function lib.colshapes.newSphere(data)
    local coords = data.coords
    return register(data --[[@as CColshape]], CreateColshapeSphere(coords.x, coords.y, coords.z, data.radius))
end

--- A vertical cylinder standing on `coords`.
---@param data ColshapeCylinderProperties
---@return CColshape
function lib.colshapes.newCylinder(data)
    local coords = data.coords
    return register(data --[[@as CColshape]], CreateColshapeCylinder(coords.x, coords.y, coords.z, data.radius, data.height))
end

--- A rotated rectangle around `coords`, with no height limit.
---@param data ColshapeRectangleProperties
---@return CColshape
function lib.colshapes.newRectangle(data)
    local coords = data.coords
    local heading = data.heading or (type(coords) == 'vector4' and coords.w) or 0.0
    return register(data --[[@as CColshape]], CreateColshapeRectangle(coords.x, coords.y, coords.z, data.width, data.depth, heading))
end
