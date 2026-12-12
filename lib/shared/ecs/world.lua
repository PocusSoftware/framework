local schema = require('lib.shared.ecs.schema')

local error = error
local pairs = pairs
local setmetatable = setmetatable
local tostring = tostring
local xpcall = xpcall
local traceback = debug.traceback

local INDEX_BITS <const> = 24
local INDEX_MASK <const> = (1 << INDEX_BITS) - 1
local MAX_BITS <const> = 62
local CHILD_OF <const> = schema.ChildOf

local OP_ADD <const> = 1
local OP_REMOVE <const> = 2
local OP_DESTROY <const> = 3

---@alias EcsEntity integer

---@class EcsSet
---@field entity EcsEntity[]
---@field slot table<EcsEntity, integer>
---@field count integer
---@field version integer

---@class EcsStore : EcsSet
---@field def EcsDef
---@field index table<string, table<any, EcsEntity>>
---@field [string] any[]

---@class EcsQuery : EcsSet
---@field with integer
---@field without integer

---@class EcsTracker : EcsSet
---@field disabled? boolean
---@field kind 'added' | 'removed' | 'changed'
---@field def EcsDef

---@class EcsWorld
---@field strict boolean
---@field generations table<integer, integer>
---@field masks table<integer, integer>
---@field free integer[]
---@field freeCount integer
---@field top integer
---@field living integer
---@field bitOf table<integer, integer>
---@field bitDefs table<integer, EcsDef> keyed by bit value
---@field bitCount integer
---@field stores table<integer, EcsStore>
---@field queries table<string, EcsQuery>
---@field queryList EcsQuery[]
---@field trackers table<string, table<integer, EcsTracker[]>>
---@field childrenOf table<EcsEntity, table<EcsEntity, boolean>>
---@field deferring integer
---@field pending integer
---@field reserved? table<table, table<any, EcsEntity>> queued keys by index
---@field ops integer[]
---@field opEntities EcsEntity[]
---@field opDefs (EcsDef | false)[]
---@field opValues (table | false)[]
---@field onDestroy? fun(entity: EcsEntity)
---@field onError? fun(message: string)
local World = {}
World.__index = World

local storage = {
    INDEX_BITS = INDEX_BITS,
    INDEX_MASK = INDEX_MASK,
}

---@param set EcsSet
---@param entity EcsEntity
---@return integer
local function setInsert(set, entity)
    local slot = set.count + 1
    set.entity[slot] = entity
    set.slot[entity] = slot
    set.count = slot
    set.version += 1
    return slot
end

---@param set EcsSet
---@param entity EcsEntity
---@return integer? slot
---@return integer last
local function setRemove(set, entity)
    local slot = set.slot[entity]
    local last = set.count
    if slot == nil then return nil, last end

    local entities = set.entity
    if slot ~= last then
        local moved = entities[last]
        entities[slot] = moved
        set.slot[moved] = slot
    end
    entities[last] = nil
    set.slot[entity] = nil
    set.count = last - 1
    set.version += 1
    return slot, last
end

---@return EcsSet
local function newSet()
    return { entity = {}, slot = {}, count = 0, version = 0 }
end

---@param world EcsWorld
---@param def EcsDef
---@return integer
local function bitFor(world, def)
    local bit = world.bitOf[def.id]
    if bit then return bit end

    local position = world.bitCount
    if position >= MAX_BITS then
        error(('ecs world has no bit left for %s (max %d per world)'):format(def.name, MAX_BITS), 3)
    end
    bit = 1 << position
    world.bitOf[def.id] = bit
    world.bitDefs[bit] = def
    world.bitCount = position + 1
    return bit
end

---@param world EcsWorld
---@param def EcsDef
---@return EcsStore
local function storeFor(world, def)
    local store = world.stores[def.id]
    if store then return store end

    store = newSet() --[[@as EcsStore]]
    store.def = def
    store.index = {}
    local fields = def.fields
    for i = 1, #fields do
        store[fields[i]] = {}
    end
    for field in pairs(def.indexed) do
        store.index[field] = {}
    end
    world.stores[def.id] = store
    bitFor(world, def)
    return store
end

---@param query EcsQuery
---@param mask integer
---@return boolean
local function matches(query, mask)
    return mask & query.with == query.with and mask & query.without == 0
end

---@param world EcsWorld
---@param entity EcsEntity
---@param before integer
---@param after integer
local function refreshQueries(world, entity, before, after)
    local queries = world.queryList
    for i = 1, #queries do
        local query = queries[i]
        local was, is = matches(query, before), matches(query, after)
        if was ~= is then
            if is then
                setInsert(query, entity)
            else
                setRemove(query, entity)
            end
        end
    end
end

---@param list EcsTracker[]
---@param entity EcsEntity
local function notify(list, entity)
    for i = 1, #list do
        local tracker = list[i]
        if not tracker.disabled and tracker.slot[entity] == nil then
            setInsert(tracker, entity)
        end
    end
end

---@param world EcsWorld
---@param entity EcsEntity
---@return boolean
local function isAlive(world, entity)
    local index = entity & INDEX_MASK
    return world.masks[index] ~= nil and world.generations[index] == entity >> INDEX_BITS
end

---@param world EcsWorld
---@param child EcsEntity
---@param parent EcsEntity
---@return boolean
local function wouldCycle(world, child, parent)
    if parent == child then return true end
    if not world.childrenOf[child] then return false end

    local links = world.stores[CHILD_OF.id]
    while parent do
        local slot = links.slot[parent]
        if not slot then return false end
        parent = links.parent[slot]
        if parent == child then return true end
    end
    return false
end

---@param world EcsWorld
---@param child EcsEntity
---@param parent EcsEntity
local function linkChild(world, child, parent)
    if not parent then return end
    local list = world.childrenOf[parent]
    if list == nil then
        list = {}
        world.childrenOf[parent] = list
    end
    list[child] = true
end

---@param world EcsWorld
---@param child EcsEntity
---@param parent EcsEntity
local function unlinkChild(world, child, parent)
    local list = parent and world.childrenOf[parent]
    if list then
        list[child] = nil
    end
end

---@param world EcsWorld
---@param hook fun(store: EcsStore, slot: integer, entity: EcsEntity, world: EcsWorld)
---@param kind string
---@param def EcsDef
---@param store EcsStore
---@param slot integer
---@param entity EcsEntity
local function runHook(world, hook, kind, def, store, slot, entity)
    local ok, err = xpcall(hook, traceback, store, slot, entity, world)
    if not ok and world.onError then
        world.onError(('ecs %s hook of %s failed: %s'):format(kind, def.name, tostring(err)))
    end
end

---@param store EcsStore
---@param field string
---@param slot integer
---@param entity EcsEntity
---@param value any
local function indexValue(store, field, slot, entity, value)
    local index = store.index[field]
    if index == nil then return end

    local old = store[field][slot]
    if old ~= nil and index[old] == entity then
        index[old] = nil
    end
    if value ~= nil then
        index[value] = entity
    end
end

---@param world EcsWorld
---@param entity EcsEntity
---@param def EcsDef
---@param values table?
---@return integer?
local function addNow(world, entity, def, values)
    if not isAlive(world, entity) then return nil end

    local store = storeFor(world, def)
    local fields = def.fields
    local slot = store.slot[entity]

    if slot then
        if values then
            for i = 1, #fields do
                local field = fields[i]
                local value = values[field]
                if value ~= nil then
                    indexValue(store, field, slot, entity, value)
                    if def == CHILD_OF and field == 'parent' then
                        unlinkChild(world, entity, store.parent[slot])
                        linkChild(world, entity, value)
                    end
                    store[field][slot] = value
                end
            end
            if def.track then
                local changed = world.trackers.changed[def.id]
                if changed then notify(changed, entity) end
            end
        end
        return slot
    end

    slot = setInsert(store, entity)
    local defaults = def.defaults
    for i = 1, #fields do
        local field = fields[i]
        local value = values and values[field]
        if value == nil then
            value = defaults[field]
        end
        local index = store.index[field]
        if index and value ~= nil then index[value] = entity end
        store[field][slot] = value
    end

    if def == CHILD_OF then
        linkChild(world, entity, store.parent[slot])
    end

    local index = entity & INDEX_MASK
    local before = world.masks[index]
    local after = before | world.bitOf[def.id]
    world.masks[index] = after
    if #world.queryList > 0 then refreshQueries(world, entity, before, after) end
    local added = world.trackers.added[def.id]
    if added then notify(added, entity) end
    if def.track then
        local changed = world.trackers.changed[def.id]
        if changed then notify(changed, entity) end
    end

    local hook = def.onAdd
    if hook then
        runHook(world, hook, 'onAdd', def, store, slot, entity)
    end
    return slot
end

---@param world EcsWorld
---@param entity EcsEntity
---@param def EcsDef
local function detach(world, entity, def)
    local store = world.stores[def.id]
    local slot = store.slot[entity]

    local hook = def.onRemove
    if hook then
        -- The hook still needs the old row. Apply structural changes after detaching it.
        world.deferring += 1
        runHook(world, hook, 'onRemove', def, store, slot, entity)
        world.deferring -= 1
    end

    if def == CHILD_OF then
        unlinkChild(world, entity, store.parent[slot])
    end

    local indexed = def.indexFields
    for i = 1, #indexed do
        local field = indexed[i]
        local index = store.index[field]
        local value = store[field][slot]
        if value ~= nil and index[value] == entity then
            index[value] = nil
        end
    end

    local _, last = setRemove(store, entity)
    local fields = def.fields
    for i = 1, #fields do
        local column = store[fields[i]]
        column[slot] = column[last]
        column[last] = nil
    end

    local removed = world.trackers.removed[def.id]
    if removed then notify(removed, entity) end
end

---@param world EcsWorld
---@param entity EcsEntity
---@param def EcsDef
local function removeNow(world, entity, def)
    if not isAlive(world, entity) then return end

    local bit = world.bitOf[def.id]
    local index = entity & INDEX_MASK
    local before = world.masks[index]
    if bit == nil or before & bit == 0 then return end

    detach(world, entity, def)
    local after = before & ~bit
    world.masks[index] = after
    if #world.queryList > 0 then refreshQueries(world, entity, before, after) end
end

---@param world EcsWorld
---@param entity EcsEntity
local function destroyNow(world, entity)
    if not isAlive(world, entity) then return end

    local children = world.childrenOf[entity]
    if children then
        world.childrenOf[entity] = nil
        -- Unlinking a child can no longer mutate this detached set.
        for child in pairs(children) do
            destroyNow(world, child)
        end
    end

    local index = entity & INDEX_MASK
    local mask = world.masks[index]
    if mask ~= 0 then
        if #world.queryList > 0 then refreshQueries(world, entity, mask, 0) end
        local bitDefs = world.bitDefs
        -- Visit only the attached components, in the same order as registration.
        while mask ~= 0 do
            local bit = mask & -mask
            detach(world, entity, bitDefs[bit])
            mask = mask & (mask - 1)
        end
    end

    world.masks[index] = nil
    world.generations[index] += 1
    world.living -= 1
    if world.onDestroy then world.onDestroy(entity) end
    local freeCount = world.freeCount + 1
    world.free[freeCount] = index
    world.freeCount = freeCount
end

---@param world EcsWorld
---@param op integer
---@param entity EcsEntity
---@param def EcsDef?
---@param values table?
local function enqueue(world, op, entity, def, values)
    local n = world.pending + 1
    world.pending = n
    world.ops[n] = op
    world.opEntities[n] = entity
    world.opDefs[n] = def or false
    world.opValues[n] = values or false
end

---@param self EcsWorld
local function drain(self)
    self.deferring = 1
    local cycle = false
    local ops, entities, opDefs, opValues = self.ops, self.opEntities, self.opDefs, self.opValues
    local i = 1
    while i <= self.pending do
        local op, entity, def, values = ops[i], entities[i], opDefs[i], opValues[i]
        if op == OP_ADD then
            if def == CHILD_OF and values and wouldCycle(self, entity, values.parent) then
                cycle = true
            else
                addNow(self, entity, def --[[@as EcsDef]], values or nil)
            end
        elseif op == OP_REMOVE then
            removeNow(self, entity, def --[[@as EcsDef]])
        else
            destroyNow(self, entity)
        end
        ops[i], entities[i], opDefs[i], opValues[i] = nil, nil, nil, nil
        i += 1
    end
    self.pending = 0
    self.reserved = nil
    self.deferring = 0
    if cycle then
        if self.onError then
            self.onError('ecs ChildOf cycle')
        else
            error('ecs ChildOf cycle', 2)
        end
    end
end

---@param strict boolean?
---@param onError? fun(message: string)
---@return EcsWorld
function storage.new(strict, onError)
    local world = setmetatable({
        strict = strict == true,
        onError = onError,
        generations = {},
        masks = {},
        free = {},
        freeCount = 0,
        top = 0,
        living = 0,
        bitOf = {},
        bitDefs = {},
        bitCount = 0,
        stores = {},
        queries = {},
        queryList = {},
        trackers = { added = {}, removed = {}, changed = {} },
        childrenOf = {},
        deferring = 0,
        pending = 0,
        ops = {},
        opEntities = {},
        opDefs = {},
        opValues = {},
    }, World)

    if world.strict then
        require('lib.shared.ecs.strict').install(world)
    end
    return world
end

---@return EcsEntity
function World:create()
    local index
    local freeCount = self.freeCount
    if freeCount > 0 then
        index = self.free[freeCount]
        self.free[freeCount] = nil
        self.freeCount = freeCount - 1
    else
        index = self.top + 1
        if index > INDEX_MASK then
            error('ecs world entity limit reached', 2)
        end
        self.top = index
        self.generations[index] = 0
    end

    self.masks[index] = 0
    self.living += 1
    return index | (self.generations[index] << INDEX_BITS)
end

---@param entity EcsEntity
---@return boolean
function World:alive(entity)
    return isAlive(self, entity)
end

---@param components table<EcsDef, table>
---@return EcsEntity
function World:spawn(components)
    local entity = self:create()
    for def, values in pairs(components) do
        self:add(entity, def, values)
    end
    return entity
end

---@param entity EcsEntity
---@param def EcsDef
---@param values table?
---@return integer?
function World:add(entity, def, values)
    if self.deferring > 0 then
        enqueue(self, OP_ADD, entity, def, values)
        return nil
    end
    if def == CHILD_OF and values and wouldCycle(self, entity, values.parent) then
        error('ecs ChildOf cycle', 2)
    end
    return addNow(self, entity, def, values)
end

---@param entity EcsEntity
---@param def EcsDef
function World:remove(entity, def)
    if self.deferring > 0 then
        enqueue(self, OP_REMOVE, entity, def)
        return
    end
    removeNow(self, entity, def)
    if self.pending > 0 then drain(self) end
end

---@param entity EcsEntity
function World:destroy(entity)
    if self.deferring > 0 then
        enqueue(self, OP_DESTROY, entity)
        return
    end
    destroyNow(self, entity)
    if self.pending > 0 then drain(self) end
end

---@param entity EcsEntity
---@param def EcsDef
---@return boolean
function World:has(entity, def)
    local bit = self.bitOf[def.id]
    if bit == nil or not isAlive(self, entity) then return false end
    return self.masks[entity & INDEX_MASK] & bit ~= 0
end

---@param entity EcsEntity
---@param def EcsDef
---@param field string
---@return any
function World:read(entity, def, field)
    local store = self.stores[def.id]
    local slot = store and store.slot[entity]
    if slot == nil then return nil end
    return store[field][slot]
end

---@param entity EcsEntity
---@param def EcsDef
---@param field string
---@param value any
function World:set(entity, def, field, value)
    local store = self.stores[def.id]
    local slot = store and store.slot[entity]
    if slot == nil then return end

    indexValue(store, field, slot, entity, value)
    if def == CHILD_OF and field == 'parent' then
        if wouldCycle(self, entity, value) then error('ecs ChildOf cycle', 2) end
        unlinkChild(self, entity, store.parent[slot])
        linkChild(self, entity, value)
    end
    store[field][slot] = value
    if def.track then
        local changed = self.trackers.changed[def.id]
        if changed then notify(changed, entity) end
    end
end

---@param def EcsDef
---@param field string
---@param value any
---@return EcsEntity?
function World:find(def, field, value)
    local store = self.stores[def.id]
    local index = store and store.index[field]
    if index == nil then
        if not def.indexed[field] then
            error(('ecs %s.%s is not indexed'):format(def.name, field), 2)
        end
        return nil
    end
    return index[value]
end

---@param entity EcsEntity
---@return EcsEntity[]
function World:children(entity)
    local list = {}
    local children = self.childrenOf[entity]
    if children then
        for child in pairs(children) do
            list[#list + 1] = child
        end
    end
    return list
end

---@param def EcsDef
---@return EcsStore
function World:store(def)
    return storeFor(self, def)
end

---@param with EcsDef[]
---@param without EcsDef[]?
---@param trackerOnly? boolean
---@return EcsQuery
function World:query(with, without, trackerOnly)
    local withMask, withoutMask = 0, 0
    for i = 1, #with do
        withMask |= bitFor(self, with[i])
    end
    if without then
        for i = 1, #without do
            withoutMask |= bitFor(self, without[i])
        end
    end
    if withMask == 0 then
        -- Tracker-only queries use this mask as a predicate, never as a live set.
        if not trackerOnly then error('ecs query needs at least one component in with', 2) end
        local filter = newSet() --[[@as EcsQuery]]
        filter.with, filter.without = 0, withoutMask
        return filter
    end

    local key = withMask .. ':' .. withoutMask
    local query = self.queries[key]
    if query then return query end

    query = newSet() --[[@as EcsQuery]]
    query.with, query.without = withMask, withoutMask
    local generations = self.generations
    for index, mask in pairs(self.masks) do
        if matches(query, mask) then
            setInsert(query, index | (generations[index] << INDEX_BITS))
        end
    end

    self.queries[key] = query
    self.queryList[#self.queryList + 1] = query
    return query
end

---@param kind 'added' | 'removed' | 'changed'
---@param def EcsDef
---@return EcsTracker
function World:tracker(kind, def)
    if kind == 'changed' and not def.track then
        error(('ecs changed tracking needs track or replicate on %s'):format(def.name), 2)
    end
    bitFor(self, def)

    local tracker = newSet() --[[@as EcsTracker]]
    tracker.kind, tracker.def = kind, def
    local byDef = self.trackers[kind]
    local list = byDef[def.id]
    if list == nil then
        list = {}
        byDef[def.id] = list
    end
    list[#list + 1] = tracker
    return tracker
end

---@param tracker EcsTracker
function World:clearTracker(tracker)
    local entities, slots = tracker.entity, tracker.slot
    for i = tracker.count, 1, -1 do
        slots[entities[i]] = nil
        entities[i] = nil
    end
    tracker.count = 0
    tracker.version += 1
end

function World:defer()
    self.deferring += 1
end

function World:flush()
    self.deferring -= 1
    if self.deferring == 0 and self.pending > 0 then drain(self) end
end

function World:clear()
    local generations, masks = self.generations, self.masks
    local list = {}
    for index in pairs(masks) do
        list[#list + 1] = index | (generations[index] << INDEX_BITS)
    end
    for i = 1, #list do
        destroyNow(self, list[i])
    end
    if self.deferring == 0 and self.pending > 0 then drain(self) end
end

---@param world EcsWorld
---@param query EcsQuery
---@param entity EcsEntity
---@return boolean
function storage.matchesEntity(world, query, entity)
    if not isAlive(world, entity) then return false end
    return matches(query, world.masks[entity & INDEX_MASK])
end

storage.World = World
storage.isAlive = isAlive

return storage
