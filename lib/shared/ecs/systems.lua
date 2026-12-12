local schema = require('lib.shared.ecs.schema')
local storage = require('lib.shared.ecs.world')
local events = require('lib.shared.ecs.events')
local replication = require('lib.shared.ecs.replication')

local error = error
local ipairs = ipairs
local pairs = pairs
local xpcall = xpcall
local traceback = debug.traceback
local select = select
local setmetatable = setmetatable
local tostring = tostring
local type = type
local sort = table.sort
local move = table.move
local unpack = table.unpack
local isAlive = storage.isAlive
local matchesEntity = storage.matchesEntity

local PHASES <const> = { 'read', 'update', 'apply', 'write', 'replicate' }
local PHASE_ORDER <const> = { read = 1, update = 2, apply = 3, write = 4, replicate = 5 }
local CLAIMABLE <const> = schema.Claimable
local EMPTY <const> = {}

---@class EcsSystemSpec
---@field name string
---@field run fun(ctx: EcsContext)
---@field phase? 'read' | 'update' | 'apply' | 'write' | 'replicate'
---@field interval? integer
---@field after? string[]
---@field enabled? boolean
---@field query? { with?: EcsDef[], without?: EcsDef[], added?: EcsDef[], removed?: EcsDef[], changed?: EcsDef[] }
---@field reads? EcsDef[]
---@field writes? EcsDef[]
---@field emits? EcsDef[]
---@field receives? EcsDef[]
---@field schedules? EcsDef[]
---@field resources? { read?: EcsDef[], write?: EcsDef[] }

---@class EcsContext
---@field name string
---@field now integer
---@field dt integer
---@field entities EcsEntity[]
---@field count integer
---@field view fun(def: EcsDef): EcsStore
---@field resource fun(def: EcsDef): table
---@field setResource fun(def: EcsDef, field: string, value: any)
---@field received fun(def: EcsDef): EcsReader
---@field emit fun(def: EcsDef, ...: any)
---@field emitAfter fun(ms: integer, def: EcsDef, ...: any)
---@field spawn fun(prefab: string | table<EcsDef, table>, overrides?: table<EcsDef, table>): EcsEntity
---@field add fun(entity: EcsEntity, def: EcsDef, values?: table)
---@field remove fun(entity: EcsEntity, def: EcsDef)
---@field destroy fun(entity: EcsEntity)
---@field set fun(entity: EcsEntity, def: EcsDef, field: string, value: any)
---@field read fun(entity: EcsEntity, def: EcsDef, field: string): any
---@field claim fun(entity: EcsEntity, by: EcsEntity): boolean
---@field has fun(entity: EcsEntity, def: EcsDef): boolean
---@field alive fun(entity: EcsEntity): boolean
---@field find fun(def: EcsDef, field: string, value: any): EcsEntity?
---@field children fun(entity: EcsEntity): EcsEntity[]
---@field enable fun(name: string, enabled: boolean)

---@class EcsCompiledSystem
---@field spec EcsSystemSpec
---@field name string
---@field phase integer
---@field order integer
---@field interval integer
---@field enabled boolean
---@field lastAt? integer
---@field nextAt integer
---@field ctx EcsContext
---@field query? EcsQuery
---@field trackers EcsTracker[]
---@field removedTrackers EcsTracker[]
---@field readers EcsReader[]
---@field list EcsEntity[]
---@field seen table<EcsEntity, boolean>
---@field emits table<EcsDef, boolean>
---@field receivesSet table<EcsDef, boolean>

---@class EcsScheduled
---@field at integer
---@field seq integer
---@field def EcsDef
---@field n integer
---@field args any[]

---@class EcsRuntime
---@field store EcsWorld
---@field strict boolean
---@field systems EcsCompiledSystem[]
---@field byName table<string, EcsCompiledSystem>
---@field channels table<integer, EcsChannel>
---@field resources table<integer, table>
---@field resourceDirty table<integer, boolean>
---@field scheduled EcsScheduled[]
---@field scheduleSeq integer
---@field logged table<string, boolean>
---@field log fun(message: string)
---@field alive fun(entity: EcsEntity): boolean
---@field mirror boolean
---@field replicator? EcsReplicator
---@field onReplicate? fun(batch: EcsSyncBatch)

local systems = {}

---@param list EcsDef[]?
---@param kinds table<string, boolean>
---@param owner string
---@param label string
---@return table<EcsDef, boolean>
local function toSet(list, kinds, owner, label)
    local set = {}
    for _, def in ipairs(list or EMPTY) do
        if type(def) ~= 'table' or not kinds[def.kind] then
            error(('ecs system %s: %s contains %s, which is not a valid %s entry'):format(owner, label, tostring(def and def.name or def), label), 4)
        end
        set[def] = true
    end
    return set
end

---@param runtime EcsRuntime
---@param def EcsDef
---@return EcsChannel
local function channelFor(runtime, def)
    local channel = runtime.channels[def.id]
    if channel == nil then
        channel = events.channel(def)
        runtime.channels[def.id] = channel
    end
    return channel
end

---@param runtime EcsRuntime
---@param def EcsDef
---@return table
local function resourceFor(runtime, def)
    local instance = runtime.resources[def.id]
    if instance == nil then
        instance = {}
        for field, value in pairs(def.defaults) do
            instance[field] = value
        end
        runtime.resources[def.id] = instance
    end
    return instance
end

---@param runtime EcsRuntime
---@param def EcsDef
---@param field string
---@param from integer
---@param to integer
local function checkPhase(runtime, def, field, from, to)
    if from == to then return end

    local set = def.phases[field]
    local allowed = set.allowed[from]
    if allowed and allowed[to] then return end

    local message = ('ecs %s.%s can not move from %s to %s'):format(def.name, field, tostring(set.names[from] or from), tostring(set.names[to] or to))
    if runtime.strict then
        error(message, 3)
    end
    if runtime.logged[message] then return end
    runtime.logged[message] = true
    runtime.log('ecs warning: ' .. message)
end

---@param message string
---@return fun()
local function refuse(message)
    return function()
        error(message, 2)
    end
end

---@param column table
---@param message string
---@return table
local function readOnlyColumn(column, message)
    return setmetatable({}, {
        __index = column,
        __newindex = refuse(message),
        __len = function() return #column end,
    })
end

---@param store EcsStore
---@param protected table<string, boolean> | true
---@param message string
---@return table
local function guardedView(store, protected, message)
    local columns = {
        entity = readOnlyColumn(store.entity, message),
        slot = readOnlyColumn(store.slot, message),
    }
    for _, field in ipairs(store.def.fields) do
        if protected == true or protected[field] then
            columns[field] = readOnlyColumn(store[field], message)
        else
            columns[field] = store[field]
        end
    end
    return setmetatable({}, {
        __index = function(_, key)
            local column = columns[key]
            if column ~= nil then return column end
            return store[key]
        end,
        __newindex = refuse(message),
    })
end

---@param instance table
---@param protected table<string, boolean> | true
---@param message string
---@return table
local function guardedResource(instance, protected, message)
    return setmetatable({}, {
        __index = instance,
        __newindex = function(_, key, value)
            if protected == true or protected[key] then
                error(message, 2)
            end
            instance[key] = value
        end,
    })
end

---@param runtime EcsRuntime
---@param when integer
---@param def EcsDef
---@param ... any
local function schedule(runtime, when, def, ...)
    if runtime.strict then
        events.validate(def, ...)
    end
    runtime.scheduleSeq += 1
    local list = runtime.scheduled
    list[#list + 1] = { at = when, seq = runtime.scheduleSeq, def = def, n = select('#', ...), args = { ... } }
end

---@param a EcsScheduled
---@param b EcsScheduled
---@return boolean
local function scheduledOrder(a, b)
    if a.at ~= b.at then return a.at < b.at end
    return a.seq < b.seq
end

---@param runtime EcsRuntime
---@param spec EcsSystemSpec
---@param order integer
---@return EcsCompiledSystem
local function compile(runtime, spec, order)
    local name = spec.name
    if type(name) ~= 'string' or not name:find('^%u%w*$') then
        error(('ecs system name %s must be PascalCase like DetectTrailHits'):format(tostring(name)), 3)
    end
    if type(spec.run) ~= 'function' then
        error(('ecs system %s has no run function'):format(name), 3)
    end
    local phase = PHASE_ORDER[spec.phase or 'update']
    if not phase then
        error(('ecs system %s has unknown phase %s'):format(name, tostring(spec.phase)), 3)
    end

    local store = runtime.store
    local strict = runtime.strict
    local storable = { component = true, tag = true }
    local reads = toSet(spec.reads, storable, name, 'reads')
    local writes = toSet(spec.writes, storable, name, 'writes')
    local emits = toSet(spec.emits, { event = true }, name, 'emits')
    local schedules = toSet(spec.schedules, { event = true }, name, 'schedules')
    local receives = toSet(spec.receives, { event = true }, name, 'receives')
    local resourceReads = toSet(spec.resources and spec.resources.read, { resource = true }, name, 'resources.read')
    local resourceWrites = toSet(spec.resources and spec.resources.write, { resource = true }, name, 'resources.write')

    if runtime.mirror then
        for def in pairs(writes) do
            if def.replicates then
                error(('ecs system %s writes %s, which is mirrored from the server and read only here'):format(name, def.name), 3)
            end
        end
        for def in pairs(resourceWrites) do
            if def.replicates then
                error(('ecs system %s writes resource %s, which is mirrored from the server and read only here'):format(name, def.name), 3)
            end
        end
    end

    local system = {
        spec = spec,
        name = name,
        phase = phase,
        order = order,
        interval = spec.interval or 0,
        enabled = true,
        nextAt = 0,
        trackers = {},
        removedTrackers = {},
        readers = {},
        list = {},
        seen = {},
    }

    local query = spec.query
    if query then
        local with = query.with or EMPTY
        local hasTrackers = query.added or query.removed or query.changed
        if #with == 0 and not hasTrackers then
            error(('ecs system %s: query needs with, added, removed or changed'):format(name), 3)
        end
        if #with > 0 or query.without and #query.without > 0 then
            system.query = store:query(with, query.without, #with == 0)
        end
        for _, def in ipairs(query.added or EMPTY) do
            system.trackers[#system.trackers + 1] = store:tracker('added', def)
        end
        for _, def in ipairs(query.changed or EMPTY) do
            system.trackers[#system.trackers + 1] = store:tracker('changed', def)
        end
        for _, def in ipairs(query.removed or EMPTY) do
            for _, withDef in ipairs(with) do
                if withDef == def then
                    error(('ecs system %s: %s can not be in both with and removed'):format(name, def.name), 3)
                end
            end
            system.removedTrackers[#system.removedTrackers + 1] = store:tracker('removed', def)
        end
    end

    local views = {}
    for def in pairs(reads) do
        if def.kind == 'component' and not writes[def] then
            local view = store:store(def)
            views[def] = strict and guardedView(view, true, ('ecs system %s only reads %s'):format(name, def.name)) or view
        end
    end
    for def in pairs(writes) do
        if def.kind == 'component' then
            local view = store:store(def)
            if strict then
                local protected = {}
                for _, field in ipairs(def.fields) do
                    if def.track or def.indexed[field] or def == schema.ChildOf then
                        protected[field] = true
                    end
                end
                view = guardedView(view, protected, ('ecs system %s: write tracked or indexed fields of %s through ctx.set'):format(name, def.name))
            end
            views[def] = view
        end
    end

    local resourceViews = {}
    for def in pairs(resourceReads) do
        local instance = resourceFor(runtime, def)
        resourceViews[def] = strict and guardedResource(instance, true, ('ecs system %s only reads %s'):format(name, def.name)) or instance
    end
    for def in pairs(resourceWrites) do
        local instance = resourceFor(runtime, def)
        resourceViews[def] = strict and guardedResource(instance, def.replicated, ('ecs system %s: write replicated fields of %s through ctx.setResource'):format(name, def.name)) or instance
    end

    local readerOf = {}
    for def in pairs(receives) do
        local reader = events.reader(channelFor(runtime, def))
        readerOf[def] = reader
        system.readers[#system.readers + 1] = reader
    end

    local function denied(what, def)
        error(('ecs system %s did not declare %s %s'):format(name, what, def and def.name or tostring(def)), 3)
    end

    local function canRead(def)
        return reads[def] or writes[def]
    end

    local ctx = { name = name, now = 0, dt = 0, entities = EMPTY, count = 0 }

    function ctx.view(def)
        local view = views[def]
        if view == nil then denied('reads or writes', def) end
        return view
    end

    function ctx.resource(def)
        local instance = resourceViews[def]
        if instance == nil then denied('resources', def) end
        return instance
    end

    function ctx.setResource(def, field, value)
        if not resourceWrites[def] then denied('resources.write', def) end
        systems.setResource(runtime, def, field, value)
    end

    function ctx.received(def)
        local reader = readerOf[def]
        if reader == nil then denied('receives', def) end
        return reader
    end

    function ctx.emit(def, ...)
        if not emits[def] then denied('emits', def) end
        events.push(channelFor(runtime, def), strict, ...)
    end

    function ctx.emitAfter(ms, def, ...)
        if not emits[def] and not schedules[def] then denied('emits or schedules', def) end
        schedule(runtime, ctx.now + ms, def, ...)
    end

    function ctx.spawn(prefab, overrides)
        local components = type(prefab) == 'string' and schema.resolvePrefab(prefab, overrides) or prefab
        for def in pairs(components) do
            if not writes[def] then denied('writes', def) end
        end
        return store:spawn(components)
    end

    function ctx.add(entity, def, values)
        if not writes[def] then denied('writes', def) end
        store:add(entity, def, values)
    end

    function ctx.remove(entity, def)
        if not writes[def] then denied('writes', def) end
        store:remove(entity, def)
    end

    function ctx.destroy(entity)
        store:destroy(entity)
    end

    function ctx.set(entity, def, field, value)
        if not writes[def] then denied('writes', def) end
        store:set(entity, def, field, value)
    end

    function ctx.read(entity, def, field)
        if not canRead(def) then denied('reads', def) end
        return store:read(entity, def, field)
    end

    function ctx.claim(entity, by)
        if not writes[CLAIMABLE] then denied('writes', CLAIMABLE) end
        local claimables = store:store(CLAIMABLE)
        local slot = claimables.slot[entity]
        if slot == nil or claimables.claimedBy[slot] ~= false then return false end
        claimables.claimedBy[slot] = by
        return true
    end

    function ctx.has(entity, def)
        return store:has(entity, def)
    end

    function ctx.alive(entity)
        return isAlive(store, entity)
    end

    function ctx.find(def, field, value)
        if not canRead(def) then denied('reads', def) end
        return store:find(def, field, value)
    end

    function ctx.children(entity)
        return store:children(entity)
    end

    function ctx.enable(target, enabled)
        systems.enable(runtime, target, enabled)
    end

    system.ctx = ctx
    system.emits = emits
    system.receivesSet = receives
    return system
end

---@param list EcsCompiledSystem[]
---@return EcsCompiledSystem[]
local function orderSystems(list)
    local byName = {}
    for _, system in ipairs(list) do
        byName[system.name] = system
    end

    sort(list, function(a, b)
        if a.phase ~= b.phase then return a.phase < b.phase end
        return a.order < b.order
    end)

    local ordered, placed, visiting = {}, {}, {}
    local function place(system)
        if placed[system] then return end
        if visiting[system] then
            error(('ecs system %s is part of an after cycle'):format(system.name), 4)
        end
        visiting[system] = true
        for _, dependency in ipairs(system.spec.after or EMPTY) do
            local target = byName[dependency]
            if target == nil then
                error(('ecs system %s runs after unknown system %s'):format(system.name, dependency), 4)
            end
            if target.phase > system.phase then
                error(('ecs system %s can not run after %s, which is in a later phase'):format(system.name, dependency), 4)
            end
            if target.phase == system.phase then
                place(target)
            end
        end
        visiting[system] = nil
        placed[system] = true
        ordered[#ordered + 1] = system
    end

    for phase = 1, #PHASES do
        for _, system in ipairs(list) do
            if system.phase == phase then
                place(system)
            end
        end
    end
    return ordered
end

---@param runtime EcsRuntime
local function warnReadOrder(runtime)
    local list = runtime.systems
    for i, reader in ipairs(list) do
        for def in pairs(reader.receivesSet) do
            for j = i + 1, #list do
                local emitter = list[j]
                if emitter.phase == reader.phase and emitter.emits[def] then
                    runtime.log(('ecs warning: %s receives %s before %s emits it in the same phase, so it arrives one step late'):format(reader.name, def.name, emitter.name))
                end
            end
        end
    end
end

---@param store EcsWorld
---@param specs EcsSystemSpec[]
---@param log fun(message: string)
---@param mirror boolean?
---@return EcsRuntime
function systems.build(store, specs, log, mirror)
    local runtime = {
        store = store,
        strict = store.strict,
        systems = {},
        byName = {},
        channels = {},
        resources = {},
        resourceDirty = {},
        scheduled = {},
        scheduleSeq = 0,
        logged = {},
        log = log,
        mirror = mirror == true,
    }
    runtime.alive = function(entity) return isAlive(store, entity) end

    local compiled = {}
    for i, spec in ipairs(specs) do
        if runtime.byName[spec.name] then
            error(('ecs system %s is registered twice'):format(spec.name), 3)
        end
        local system = compile(runtime, spec, i)
        compiled[#compiled + 1] = system
        runtime.byName[system.name] = system
    end
    runtime.systems = orderSystems(compiled)

    for _, system in ipairs(runtime.systems) do
        if system.spec.enabled == false then
            systems.enable(runtime, system.name, false)
        end
    end

    if runtime.strict then
        warnReadOrder(runtime)
    end
    return runtime
end

---@param runtime EcsRuntime
---@param name string
---@param enabled boolean
function systems.enable(runtime, name, enabled)
    local system = runtime.byName[name]
    if system == nil then
        error(('ecs: no system named %s'):format(tostring(name)), 3)
    end
    if system.enabled == enabled then return end

    system.enabled = enabled
    system.lastAt, system.nextAt = nil, 0
    for _, reader in ipairs(system.readers) do
        events.setEnabled(reader, enabled)
    end
    for _, tracker in ipairs(system.trackers) do
        tracker.disabled = not enabled
        runtime.store:clearTracker(tracker)
    end
    for _, tracker in ipairs(system.removedTrackers) do
        tracker.disabled = not enabled
        runtime.store:clearTracker(tracker)
    end
end

---@param runtime EcsRuntime
---@param def EcsDef
---@param ... any
function systems.emit(runtime, def, ...)
    if type(def) ~= 'table' or def.kind ~= 'event' then
        error(('ecs emit: %s is not an event'):format(tostring(def and def.name or def)), 3)
    end
    events.push(channelFor(runtime, def), runtime.strict, ...)
end

---@param runtime EcsRuntime
---@param when integer
---@param def EcsDef
---@param ... any
function systems.emitAt(runtime, when, def, ...)
    if type(def) ~= 'table' or def.kind ~= 'event' then
        error(('ecs emitAfter: %s is not an event'):format(tostring(def and def.name or def)), 3)
    end
    schedule(runtime, when, def, ...)
end

---@param runtime EcsRuntime
---@param def EcsDef
---@return table
function systems.resource(runtime, def)
    if type(def) ~= 'table' or def.kind ~= 'resource' then
        error(('ecs: %s is not a resource'):format(tostring(def and def.name or def)), 3)
    end
    return resourceFor(runtime, def)
end

---@param runtime EcsRuntime
---@param def EcsDef
---@param field string
---@param value any
function systems.setResource(runtime, def, field, value)
    local instance = systems.resource(runtime, def)
    local phases = def.phases
    if phases and phases[field] then
        checkPhase(runtime, def, field, instance[field], value)
    end
    instance[field] = value
    if def.replicated[field] then
        runtime.resourceDirty[def.id] = true
    end
end

---@param runtime EcsRuntime
---@param now integer
local function deliverScheduled(runtime, now)
    local list = runtime.scheduled
    if #list == 0 then return end

    sort(list, scheduledOrder)

    local total = #list
    local delivered = 0
    for i = 1, total do
        local entry = list[i]
        if entry.at > now then break end
        events.push(channelFor(runtime, entry.def), false, unpack(entry.args, 1, entry.n))
        delivered = i
    end
    if delivered > 0 then
        move(list, delivered + 1, total, 1)
        for i = total - delivered + 1, total do
            list[i] = nil
        end
    end
end

---@param runtime EcsRuntime
---@param system EcsCompiledSystem
local function collectEntities(runtime, system)
    local ctx = system.ctx
    local query = system.query
    local trackers, removedTrackers = system.trackers, system.removedTrackers

    if #trackers == 0 and #removedTrackers == 0 then
        if query then
            ctx.entities, ctx.count = query.entity, query.count
        else
            ctx.entities, ctx.count = EMPTY, 0
        end
        return
    end

    local store = runtime.store
    local list, seen = system.list, system.seen
    local previous = #list
    local count = 0
    for t = 1, #trackers do
        local tracker = trackers[t]
        local entities = tracker.entity
        for i = 1, tracker.count do
            local entity = entities[i]
            if not seen[entity] and (query == nil and isAlive(store, entity) or query ~= nil and matchesEntity(store, query, entity)) then
                seen[entity] = true
                count += 1
                list[count] = entity
            end
        end
    end
    for t = 1, #removedTrackers do
        local tracker = removedTrackers[t]
        local entities = tracker.entity
        for i = 1, tracker.count do
            local entity = entities[i]
            if not seen[entity] and (query == nil or not isAlive(store, entity) or matchesEntity(store, query, entity)) then
                seen[entity] = true
                count += 1
                list[count] = entity
            end
        end
    end
    for i = count + 1, previous do
        list[i] = nil
    end
    for i = 1, count do
        seen[list[i]] = nil
    end
    ctx.entities, ctx.count = list, count
end

---@param runtime EcsRuntime
---@param system EcsCompiledSystem
---@param err any
local function report(runtime, system, err)
    local text = tostring(err)
    local key = system.name .. ':' .. text:match('^[^\n]*')
    if runtime.logged[key] then return end
    runtime.logged[key] = true
    runtime.log(('SCRIPT ERROR: ecs system %s failed: %s'):format(system.name, text))
end

---@param runtime EcsRuntime
---@param system EcsCompiledSystem
---@param now integer
local function runSystem(runtime, system, now)
    local store = runtime.store
    local ctx = system.ctx
    ctx.now = now

    collectEntities(runtime, system)
    local readers = system.readers
    local alive = runtime.alive
    for r = 1, #readers do
        events.receive(readers[r], alive)
    end

    store:defer()
    local ok, err = xpcall(system.spec.run, traceback, ctx)
    store:flush()

    local trackers, removedTrackers = system.trackers, system.removedTrackers
    for t = 1, #trackers do
        store:clearTracker(trackers[t])
    end
    for t = 1, #removedTrackers do
        store:clearTracker(removedTrackers[t])
    end

    if not ok then
        report(runtime, system, err)
    end
end

---@param runtime EcsRuntime
---@param now integer
---@param def EcsDef
---@param ... any
function systems.dispatch(runtime, now, def, ...)
    systems.emit(runtime, def, ...)

    local list = runtime.systems
    for i = 1, #list do
        local system = list[i]
        if system.enabled and system.receivesSet[def] then
            system.ctx.dt = 0
            runSystem(runtime, system, now)
        end
    end
end

---@param runtime EcsRuntime
---@param now integer
---@param leaving? EcsEntity[]
function systems.step(runtime, now, leaving)
    deliverScheduled(runtime, now)

    local list = runtime.systems
    for i = 1, #list do
        local system = list[i]
        if system.enabled and now >= system.nextAt then
            system.ctx.dt = system.lastAt and now - system.lastAt or 0
            system.lastAt = now
            system.nextAt = now + system.interval
            runSystem(runtime, system, now)
        end
    end

    for _, channel in pairs(runtime.channels) do
        events.compact(channel)
    end

    -- PlayerLeft readers need the entity through the last system, but mirrors
    -- must see its destruction in this same batch.
    if leaving then
        for i = #leaving, 1, -1 do
            local entity = leaving[i]
            if isAlive(runtime.store, entity) then runtime.store:destroy(entity) end
            leaving[i] = nil
        end
    end

    local replicator = runtime.replicator
    if replicator then
        local batch = replication.collect(replicator, runtime.resources, runtime.resourceDirty, now)
        if batch then
            runtime.onReplicate(batch)
        end
    end
end

return systems
