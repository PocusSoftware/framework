local schema = require('lib.shared.ecs.schema')
local storage = require('lib.shared.ecs.world')
local systems = require('lib.shared.ecs.systems')
local core = require('lib.shared.ecs.core')
local replication = require('lib.shared.ecs.replication')

local error = error
local type = type

---@class EcsMode
---@field name string
---@field systems EcsSystemSpec[]
---@field tickInterval integer

---@class EcsModeBuilder
---@field system fun(self: EcsModeBuilder, spec: EcsSystemSpec)
---@field prefab fun(self: EcsModeBuilder, name: string, components: table<EcsDef, table>)
---@field tickInterval fun(self: EcsModeBuilder, ms: integer)

---@class EcsWorldOptions
---@field strict? boolean
---@field log? fun(message: string)
---@field clock? fun(): integer
---@field replicate? fun(batch: EcsSyncBatch)
---@field mirror? boolean

---@class EcsPublicWorld
---@field mode string
---@field tickInterval integer
---@field emit fun(self: EcsPublicWorld, def: EcsDef, ...: any)
---@field emitAfter fun(self: EcsPublicWorld, ms: integer, def: EcsDef, ...: any)
---@field read fun(self: EcsPublicWorld, entity: EcsEntity, def: EcsDef, field: string): any
---@field has fun(self: EcsPublicWorld, entity: EcsEntity, def: EcsDef): boolean
---@field alive fun(self: EcsPublicWorld, entity: EcsEntity): boolean
---@field find fun(self: EcsPublicWorld, def: EcsDef, field: string, value: any): EcsEntity?
---@field readResource fun(self: EcsPublicWorld, def: EcsDef, field: string): any
---@field step fun(self: EcsPublicWorld, now: integer)
---@field dispose fun(self: EcsPublicWorld)

---@class EcsCoreHandle
---@field addPlayer fun(serverId: integer): EcsEntity
---@field removePlayer fun(serverId: integer)
---@field emit fun(def: EcsDef, ...: any)
---@field setResource fun(def: EcsDef, field: string, value: any)
---@field emitNow fun(def: EcsDef, ...: any)
---@field snapshot fun(): EcsSyncBatch?
---@field applySync fun(batch: EcsSyncBatch, snapshot: boolean?)

---@class EcsApi
---@field worldOf fun(player?: unknown): EcsPublicWorld?
---@field worldOfGame fun(gameId: integer): EcsPublicWorld?
local ecs = {
    component = schema.component,
    tag = schema.tag,
    resource = schema.resource,
    event = schema.event,
    phases = schema.phases,
    ChildOf = schema.ChildOf,
    Claimable = schema.Claimable,
    core = core,
}

---@type table<string, EcsMode>
local modes = {}

---@param message string
local function defaultLog(message)
    if Citizen and Citizen.Trace then
        local isError = message:find('SCRIPT ERROR', 1, true) ~= nil
        Citizen.Trace((isError and '^1%s^7\n' or '%s\n'):format(message))
    else
        print(message)
    end
end

---@return boolean
local function strictFromConvar()
    return GetConvar ~= nil and GetConvar('pocus:ecs:strict', '0') == '1'
end

---@param name string
---@param setup fun(mode: EcsModeBuilder)
---@return EcsMode
function ecs.mode(name, setup)
    if type(name) ~= 'string' or not name:find('^%a[%w_]*$') then
        error(('ecs mode name %s must start with a letter and contain only letters, digits or underscores'):format(tostring(name)), 2)
    end
    if modes[name] then
        error(('ecs mode %s is already registered'):format(name), 2)
    end

    ---@type EcsMode
    local mode = { name = name, systems = {}, tickInterval = 100 }
    local builder = {}
    function builder:system(spec)
        mode.systems[#mode.systems + 1] = spec
    end
    function builder:prefab(prefabName, components)
        schema.prefab(prefabName, components)
    end
    function builder:tickInterval(ms)
        mode.tickInterval = ms
    end

    setup(builder --[[@as EcsModeBuilder]])
    modes[name] = mode
    return mode
end

---@param specs EcsSystemSpec[]
---@return EcsDef[] defs
---@return EcsDef[] resourceDefs
local function replicatedDefs(specs)
    ---@type EcsDef[], EcsDef[], table<EcsDef, boolean>
    local defs, resourceDefs, seen = { core.Player }, {}, { [core.Player] = true }
    local function consider(def)
        if def and def.replicates and not seen[def] then
            seen[def] = true
            if def.kind == 'resource' then
                resourceDefs[#resourceDefs + 1] = def
            else
                defs[#defs + 1] = def
            end
        end
    end

    for _, spec in ipairs(specs) do
        local query = spec.query or {}
        for _, list in ipairs({ spec.reads or {}, spec.writes or {}, query.with or {}, query.without or {}, query.added or {}, query.removed or {}, query.changed or {} }) do
            for _, def in ipairs(list) do consider(def) end
        end
        local resources = spec.resources or {}
        for _, list in ipairs({ resources.read or {}, resources.write or {} }) do
            for _, def in ipairs(list) do consider(def) end
        end
    end
    return defs, resourceDefs
end

---@param name string
---@return EcsMode?
function ecs.getMode(name)
    return modes[name]
end

---@param modeName string
---@param options EcsWorldOptions?
---@return EcsPublicWorld world
---@return EcsCoreHandle handle
function ecs.createWorld(modeName, options)
    local mode = modes[modeName]
    if mode == nil then
        error(('ecs mode %s is not registered'):format(tostring(modeName)), 2)
    end

    options = options or {}
    local strict = options.strict
    if strict == nil then
        strict = strictFromConvar()
    end
    local clock = options.clock or GetGameTimer

    local specs = core.systemsFor(mode.systems)
    for i = 1, #mode.systems do
        specs[#specs + 1] = mode.systems[i]
    end

    local log = options.log or defaultLog
    ---@type table<string, boolean>
    local hookErrors = {}
    local store = storage.new(strict, function(message)
        local key = message:match('^[^\n]*')
        if hookErrors[key] then return end
        hookErrors[key] = true
        log('SCRIPT ERROR: ' .. message)
    end)
    local runtime = systems.build(store, specs, log, options.mirror)

    ---@type EcsReplicator?, EcsMirror?
    local replicator, mirror
    if options.replicate or options.mirror then
        local defs, resourceDefs = replicatedDefs(specs)
        if options.replicate then
            replicator = replication.server(store, defs, resourceDefs)
            runtime.replicator = replicator
            runtime.onReplicate = options.replicate
        end
        if options.mirror then
            mirror = replication.mirror(store)
        end
    end

    local world = { mode = modeName, tickInterval = mode.tickInterval }

    function world:emit(def, ...)
        systems.emit(runtime, def, ...)
    end

    function world:emitAfter(ms, def, ...)
        systems.emitAt(runtime, clock() + ms, def, ...)
    end

    function world:read(entity, def, field)
        return store:read(entity, def, field)
    end

    function world:has(entity, def)
        return store:has(entity, def)
    end

    function world:alive(entity)
        return store:alive(entity)
    end

    function world:find(def, field, value)
        return store:find(def, field, value)
    end

    function world:readResource(def, field)
        return systems.resource(runtime, def)[field]
    end

    ---@type EcsEntity[]
    local leaving = {}

    function world:step(now)
        systems.step(runtime, now, leaving)
    end

    function world:dispose()
        store:clear()
    end

    local handle = {}

    function handle.addPlayer(serverId)
        local entity = store:find(core.Player, 'serverId', serverId)
        if entity == nil then
            entity = store:spawn({ [core.Player] = { serverId = serverId } })
        end
        systems.emit(runtime, core.PlayerJoined, serverId, entity)
        return entity
    end

    function handle.removePlayer(serverId)
        local entity = store:find(core.Player, 'serverId', serverId)
        systems.emit(runtime, core.PlayerLeft, serverId, entity or false)
        if entity then
            store:remove(entity, core.Player)
            leaving[#leaving + 1] = entity
        end
    end

    function handle.emit(def, ...)
        systems.emit(runtime, def, ...)
    end

    function handle.emitNow(def, ...)
        systems.dispatch(runtime, clock(), def, ...)
    end

    function handle.setResource(def, field, value)
        systems.setResource(runtime, def, field, value)
    end

    function handle.snapshot()
        if replicator == nil then return nil end
        return replication.snapshot(replicator, runtime.resources, clock())
    end

    function handle.applySync(batch, snapshot)
        if mirror == nil then
            error(('ecs world %s is not a mirror'):format(modeName), 2)
        end
        replication.apply(mirror, runtime.resources, batch, snapshot == true, clock())
    end

    return world --[[@as EcsPublicWorld]], handle --[[@as EcsCoreHandle]]
end

return ecs
