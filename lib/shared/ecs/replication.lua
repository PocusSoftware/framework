local schema = require('lib.shared.ecs.schema')
local storage = require('lib.shared.ecs.world')

local ipairs = ipairs
local next = next
local pairs = pairs
local isAlive = storage.isAlive

---@class EcsSyncBatch
---@field now integer
---@field spawn EcsEntity[]
---@field destroy EcsEntity[]
---@field set table<EcsEntity, table<string, table | boolean>>
---@field remove table<EcsEntity, string[]>
---@field resources table<string, table>

---@class EcsReplicator
---@field store EcsWorld
---@field defs EcsDef[]
---@field resourceDefs EcsDef[]
---@field added table<integer, EcsTracker>
---@field removed table<integer, EcsTracker>
---@field changed table<integer, EcsTracker>
---@field known table<EcsEntity, boolean>
---@field batch? EcsSyncBatch

---@class EcsMirror
---@field store EcsWorld
---@field toLocal table<EcsEntity, EcsEntity>
---@field toServer table<EcsEntity, EcsEntity>

local replication = {}

---@param now integer
---@return EcsSyncBatch
local function newBatch(now)
    return { now = now, spawn = {}, destroy = {}, set = {}, remove = {}, resources = {} }
end

---@param batch EcsSyncBatch
---@return boolean
local function isEmpty(batch)
    return #batch.spawn == 0 and #batch.destroy == 0 and next(batch.set) == nil and next(batch.remove) == nil and next(batch.resources) == nil
end

---@param store EcsStore
---@param def EcsDef
---@param slot integer
---@return table | boolean
local function valuesOf(store, def, slot)
    if def.kind == 'tag' then return true end
    local values = {}
    for field in pairs(def.replicated) do
        values[field] = store[field][slot]
    end
    return values
end

---@param instance table
---@param def EcsDef
---@return table
local function resourceValues(instance, def)
    local values = {}
    for field in pairs(def.replicated) do
        values[field] = instance[field]
    end
    return values
end

---@param store EcsWorld
---@param defs EcsDef[]
---@param resourceDefs EcsDef[]
---@return EcsReplicator
function replication.server(store, defs, resourceDefs)
    local replicator = { store = store, defs = defs, resourceDefs = resourceDefs, added = {}, removed = {}, changed = {}, known = {} }
    for i = 1, #defs do
        local def = defs[i]
        replicator.added[def.id] = store:tracker('added', def)
        replicator.removed[def.id] = store:tracker('removed', def)
        if def.kind == 'component' then
            replicator.changed[def.id] = store:tracker('changed', def)
        end
    end
    -- The final replicated component may have disappeared in an earlier step.
    store.onDestroy = function(entity)
        if replicator.known[entity] == nil then return end
        replicator.known[entity] = nil
        local batch = replicator.batch or newBatch(0)
        replicator.batch = batch
        batch.destroy[#batch.destroy + 1] = entity
    end
    return replicator
end

---@param replicator EcsReplicator
---@param batch EcsSyncBatch
---@param entity EcsEntity
---@param def EcsDef
local function writeValues(replicator, batch, entity, def)
    local store = replicator.store:store(def)
    local slot = store.slot[entity]
    if slot == nil then return end

    if not replicator.known[entity] then
        replicator.known[entity] = true
        batch.spawn[#batch.spawn + 1] = entity
    end
    local entry = batch.set[entity]
    if entry == nil then
        entry = {}
        batch.set[entity] = entry
    end
    entry[def.name] = valuesOf(store, def, slot)
end

---@param replicator EcsReplicator
---@param batch EcsSyncBatch
---@param tracker EcsTracker
---@param def EcsDef
local function drain(replicator, batch, tracker, def)
    local store = replicator.store
    local entities = tracker.entity
    for i = 1, tracker.count do
        local entity = entities[i]
        if isAlive(store, entity) then
            writeValues(replicator, batch, entity, def)
        end
    end
    store:clearTracker(tracker)
end

---@param replicator EcsReplicator
---@param resources table<integer, table>
---@param dirty table<integer, boolean>
---@param now integer
---@return EcsSyncBatch?
function replication.collect(replicator, resources, dirty, now)
    local store = replicator.store
    local batch = replicator.batch or newBatch(now)
    replicator.batch = batch
    batch.now = now

    for _, def in ipairs(replicator.defs) do
        local id = def.id
        drain(replicator, batch, replicator.added[id], def)
        local changed = replicator.changed[id]
        if changed then
            drain(replicator, batch, changed, def)
        end

        local removed = replicator.removed[id]
        local entities = removed.entity
        for i = 1, removed.count do
            local entity = entities[i]
            if isAlive(store, entity) then
                if replicator.known[entity] ~= nil and not store:has(entity, def) then
                    local list = batch.remove[entity]
                    if list == nil then
                        list = {}
                        batch.remove[entity] = list
                    end
                    list[#list + 1] = def.name
                end
            end
        end
        store:clearTracker(removed)
    end

    for _, def in ipairs(replicator.resourceDefs) do
        if dirty[def.id] then
            dirty[def.id] = nil
            batch.resources[def.name] = resourceValues(resources[def.id] or def.defaults, def)
        end
    end

    if isEmpty(batch) then return nil end
    replicator.batch = nil
    return batch
end

---@param replicator EcsReplicator
---@param resources table<integer, table>
---@param now integer
---@return EcsSyncBatch
function replication.snapshot(replicator, resources, now)
    local batch = newBatch(now)
    local seen = {}
    for _, def in ipairs(replicator.defs) do
        local store = replicator.store:store(def)
        for i = 1, store.count do
            local entity = store.entity[i]
            if not seen[entity] then
                seen[entity] = true
                -- Snapshot-only entities still need their first broadcast spawn.
                if replicator.known[entity] == nil then replicator.known[entity] = false end
                batch.spawn[#batch.spawn + 1] = entity
            end
            local entry = batch.set[entity]
            if entry == nil then
                entry = {}
                batch.set[entity] = entry
            end
            entry[def.name] = valuesOf(store, def, i)
        end
    end
    for _, def in ipairs(replicator.resourceDefs) do
        batch.resources[def.name] = resourceValues(resources[def.id] or def.defaults, def)
    end
    return batch
end

---@param store EcsWorld
---@return EcsMirror
function replication.mirror(store)
    return { store = store, toLocal = {}, toServer = {} }
end

---@param mirror EcsMirror
---@param def EcsDef
---@param values table
---@param serverNow integer
---@param localNow integer
---@return table
local function convert(mirror, def, values, serverNow, localNow)
    local converted = {}
    for field, value in pairs(values) do
        local fieldType = def.types[field]
        if fieldType == 'entity' and value then
            value = mirror.toLocal[value] or false
        elseif fieldType == 'time' and value ~= 0 then
            value = value - serverNow + localNow
        end
        converted[field] = value
    end
    return converted
end

---@param mirror EcsMirror
---@param resources table<integer, table>
---@param batch EcsSyncBatch
---@param snapshot boolean
---@param localNow integer
function replication.apply(mirror, resources, batch, snapshot, localNow)
    local store = mirror.store
    local toLocal, toServer = mirror.toLocal, mirror.toServer

    if snapshot then
        for serverId, localId in pairs(toLocal) do
            store:destroy(localId)
            toLocal[serverId] = nil
            toServer[localId] = nil
        end
    end

    -- A replacement can reuse an indexed value (such as Player.serverId)
    -- in the same batch. Release the previous owner before applying new rows.
    for serverId, names in pairs(batch.remove or {}) do
        local entity = toLocal[serverId]
        if entity then
            for _, name in ipairs(names) do
                local def = schema.get(name)
                if def then store:remove(entity, def) end
            end
        end
    end

    for _, serverId in ipairs(batch.destroy or {}) do
        local entity = toLocal[serverId]
        if entity then
            store:destroy(entity)
            toLocal[serverId] = nil
            toServer[entity] = nil
        end
    end

    for _, serverId in ipairs(batch.spawn or {}) do
        if toLocal[serverId] == nil or not isAlive(store, toLocal[serverId]) then
            local localId = store:create()
            toLocal[serverId] = localId
            toServer[localId] = serverId
        end
    end

    for serverId, components in pairs(batch.set or {}) do
        local entity = toLocal[serverId]
        if entity then
            for name, values in pairs(components) do
                local def = schema.get(name)
                if def then
                    if values == true then
                        store:add(entity, def)
                    else
                        store:add(entity, def, convert(mirror, def, values --[[@as table]], batch.now, localNow))
                    end
                end
            end
        end
    end

    for name, values in pairs(batch.resources or {}) do
        local def = schema.get(name)
        if def then
            local instance = resources[def.id]
            if instance == nil then
                instance = {}
                for field, value in pairs(def.defaults) do instance[field] = value end
                resources[def.id] = instance
            end
            for field, value in pairs(convert(mirror, def, values, batch.now, localNow)) do
                instance[field] = value
            end
        end
    end
end

return replication
