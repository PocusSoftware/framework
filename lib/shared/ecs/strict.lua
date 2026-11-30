local schema = require('lib.shared.ecs.schema')
local storage = require('lib.shared.ecs.world')

local error = error
local pairs = pairs
local tostring = tostring
local type = type

local World = storage.World
local isAlive = storage.isAlive
local matchesType = schema.matches

local STORABLE <const> = { component = true, tag = true }

local strict = {}

---@param def any
---@param action string
local function checkDef(def, action)
    if type(def) ~= 'table' or not def.kind then
        error(('ecs %s: expected a component or tag definition, got %s'):format(action, tostring(def)), 4)
    end
    if not STORABLE[def.kind] then
        error(('ecs %s: %s %s can not be stored on an entity'):format(action, def.kind, def.name), 4)
    end
end

---@param world EcsWorld
---@param entity any
---@param action string
local function checkAlive(world, entity, action)
    if math.type(entity) ~= 'integer' or not isAlive(world, entity) then
        error(('ecs %s: entity %s is dead or stale'):format(action, tostring(entity)), 4)
    end
end

---@param def EcsDef
---@param field string
---@param value any
---@param action string
local function checkValue(def, field, value, action)
    local fieldType = def.types[field]
    if fieldType == nil then
        error(('ecs %s: %s has no field %s'):format(action, def.name, tostring(field)), 4)
    end
    if not matchesType(fieldType, value) then
        error(('ecs %s: %s.%s expects %s, got %s'):format(action, def.name, field, fieldType, type(value)), 4)
    end
end

---@param world EcsWorld
---@param def EcsDef
---@param field string
---@param value any
---@param entity EcsEntity
---@param action string
local function checkIndex(world, def, field, value, entity, action)
    if not def.indexed[field] then return end
    local owner = World.find(world, def, field, value)
    if owner ~= nil and owner ~= entity and isAlive(world, owner) then
        error(('ecs %s: %s.%s = %s is already used by entity %d'):format(action, def.name, field, tostring(value), owner), 4)
    end
end

---@param world EcsWorld
function strict.install(world)
    function world:add(entity, def, values)
        checkDef(def, 'add')
        checkAlive(self, entity, 'add')

        local existing = World.has(self, entity, def)
        if values ~= nil then
            for field, value in pairs(values) do
                checkValue(def, field, value, 'add')
                checkIndex(self, def, field, value, entity, 'add')
            end
        end
        if not existing then
            for field in pairs(def.required) do
                if def.required[field] and (values == nil or values[field] == nil) then
                    error(('ecs add: %s.%s is required'):format(def.name, field), 3)
                end
            end
        end
        return World.add(self, entity, def, values)
    end

    function world:remove(entity, def)
        checkDef(def, 'remove')
        checkAlive(self, entity, 'remove')
        World.remove(self, entity, def)
    end

    function world:destroy(entity)
        checkAlive(self, entity, 'destroy')
        World.destroy(self, entity)
    end

    function world:set(entity, def, field, value)
        checkDef(def, 'set')
        checkAlive(self, entity, 'set')
        if not World.has(self, entity, def) then
            error(('ecs set: entity %d has no %s'):format(entity, def.name), 3)
        end
        checkValue(def, field, value, 'set')
        checkIndex(self, def, field, value, entity, 'set')
        World.set(self, entity, def, field, value)
    end

    function world:read(entity, def, field)
        checkDef(def, 'read')
        checkAlive(self, entity, 'read')
        if def.types[field] == nil then
            error(('ecs read: %s has no field %s'):format(def.name, tostring(field)), 3)
        end
        return World.read(self, entity, def, field)
    end

    function world:spawn(components)
        for def, values in pairs(components) do
            checkDef(def, 'spawn')
            for field, value in pairs(values) do
                checkValue(def, field, value, 'spawn')
            end
        end
        return World.spawn(self, components)
    end
end

return strict
