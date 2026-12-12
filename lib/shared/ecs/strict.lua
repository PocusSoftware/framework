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
    local index = world:store(def).index[field]
    local pending = world.reserved and world.reserved[index]
    local owner = pending and pending[value] or index[value]
    if owner ~= nil and owner ~= entity and isAlive(world, owner) then
        error(('ecs %s: %s.%s = %s is already used by entity %d'):format(action, def.name, field, tostring(value), owner), 4)
    end
end

---@param world EcsWorld
---@param def EcsDef
---@param values table?
---@param entity EcsEntity
---@param existing boolean
local function checkFields(world, def, values, entity, existing)
    if not existing then
        local required = def.requiredFields
        for i = 1, #required do
            local field = required[i]
            if values == nil or values[field] == nil then
                error(('ecs add: %s.%s is required'):format(def.name, field), 3)
            end
        end
    end
    local indexed = def.indexFields
    for i = 1, #indexed do
        local field = indexed[i]
        local value = values and values[field]
        if value == nil and not existing then value = def.defaults[field] end
        if value ~= nil then checkIndex(world, def, field, value, entity, 'add') end
    end
end

---@param world EcsWorld
---@param entity EcsEntity
---@param def EcsDef
---@param values table?
---@param existing boolean
---@return table
local function reserve(world, entity, def, values, existing)
    local reserved = world.reserved or {}
    world.reserved = reserved
    local indexes = world:store(def).index
    -- Freeze the queued values while reserving indexed fields in the same pass.
    local copy = {}
    local fields = def.fields
    for i = 1, #fields do
        local field = fields[i]
        local value = values and values[field]
        copy[field] = value
        local index = indexes[field]
        if index then
            if value == nil and not existing then value = def.defaults[field] end
            if value ~= nil then
                local owners = reserved[index]
                if owners then
                    owners[value] = entity
                else
                    reserved[index] = { [value] = entity }
                end
            end
        end
    end
    return copy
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
            end
        end
        checkFields(self, def, values, entity, existing)
        if self.deferring > 0 and #def.indexFields > 0 then
            values = reserve(self, entity, def, values, existing)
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
            checkFields(self, def, values, 0, false)
            for field, value in pairs(values) do
                checkValue(def, field, value, 'spawn')
            end
        end
        -- Immediate add hooks may change the indexes between components.
        if self.deferring == 0 then return World.spawn(self, components) end

        -- Deferred fields were validated together before allocating an ID.
        local entity = World.create(self)
        for def, values in pairs(components) do
            local input = values
            if #def.indexFields > 0 then
                input = reserve(self, entity, def, values, false)
            end
            World.add(self, entity, def, input)
        end
        return entity
    end
end

return strict
