local error = error
local tostring = tostring
local pairs = pairs
local sort = table.sort
local type = type
local mathType = math.type

---@alias EcsFieldType 'integer' | 'number' | 'boolean' | 'string' | 'entity' | 'time' | 'vector3' | 'table'
---@alias EcsValues table<string, any>
---@alias EcsKind 'component' | 'tag' | 'resource' | 'event'

---@class EcsDefOptions
---@field replicate? boolean | string[]
---@field track? boolean
---@field index? string[]
---@field onAdd? fun(store: EcsStore, slot: integer, entity: integer, world: EcsWorld)
---@field onRemove? fun(store: EcsStore, slot: integer, entity: integer, world: EcsWorld)

---@class EcsDef
---@field id integer
---@field kind EcsKind
---@field name string
---@field fields string[]
---@field types table<string, EcsFieldType>
---@field defaults table<string, any>
---@field required table<string, boolean>
---@field replicated table<string, boolean>
---@field indexed table<string, boolean>
---@field indexFields string[]
---@field requiredFields string[]
---@field track boolean
---@field replicates boolean
---@field onAdd? fun(store: EcsStore, slot: integer, entity: integer, world: EcsWorld)
---@field onRemove? fun(store: EcsStore, slot: integer, entity: integer, world: EcsWorld)
---@field signature string
---@field phases? table<string, EcsPhases>

---@class EcsPhases
---@field name string
---@field names string[]
---@field allowed table<integer, table<integer, true>>
---@field [string] integer

local TYPES <const> = {
    integer = true,
    number = true,
    boolean = true,
    string = true,
    entity = true,
    time = true,
    vector3 = true,
    table = true,
}

local RESERVED <const> = {
    count = true,
    entity = true,
    slot = true,
    def = true,
    version = true,
    index = true,
    set = true,
}

local EVENT_RESERVED <const> = {
    count = true,
    channel = true,
    cursor = true,
    enabled = true,
    def = true,
    head = true,
    low = true,
    readers = true,
}

local schema = {}

---@type table<integer | string, EcsDef>
local defs = {}
local nextId = 0

---@type table<string, table<EcsDef, EcsValues>>
local prefabs = {}

---@type table<EcsPhases, true>
local phaseSets = {}

---@param fieldType EcsFieldType
---@param value any
---@return boolean
function schema.matches(fieldType, value)
    local valueType = type(value)
    if fieldType == 'integer' or fieldType == 'time' then
        return mathType(value) == 'integer'
    elseif fieldType == 'entity' then
        return value == false or mathType(value) == 'integer'
    end
    return valueType == fieldType
end

---@param name string
---@param spec any
---@return EcsFieldType fieldType
---@return any default
---@return boolean required
---@return EcsPhases? phases
local function parseField(name, spec)
    if phaseSets[spec] then
        return 'integer', 1, false, spec
    end

    ---@type EcsFieldType, any, boolean
    local fieldType, default, required
    if type(spec) == 'string' then
        fieldType, required = spec, true
    elseif type(spec) == 'table' then
        ---@cast spec {[1]: EcsFieldType, [2]: any}
        fieldType, default, required = spec[1], spec[2], spec[2] == nil
    end

    if not TYPES[fieldType] then
        error(('ecs field %s has unknown type %s'):format(name, tostring(fieldType)), 4)
    end
    if not required and not schema.matches(fieldType, default) then
        error(('ecs field %s default does not match type %s'):format(name, fieldType), 4)
    end
    if fieldType == 'table' and not required then
        error(('ecs field %s of type table can not have a default'):format(name), 4)
    end
    return fieldType, default, required
end

---@param kind EcsKind
---@param name string
---@param spec table<string, any>?
---@param options EcsDefOptions?
---@return EcsDef
local function define(kind, name, spec, options)
    if type(name) ~= 'string' or not name:find('^%a[%w_]*%.%u[%w]*$') then
        error(('ecs %s name %s must look like addon.Name'):format(kind, tostring(name)), 3)
    end

    ---@type string[], table<string, EcsFieldType>, EcsValues, table<string, boolean>
    local fields, types, defaults, required = {}, {}, {}, {}
    ---@type table<string, EcsPhases>?
    local phases
    if kind == 'event' then
        ---@type {[1]:string, [2]: EcsFieldType}[]
        local list = spec or {}
        for i = 1, #list do
            local entry = list[i]
            local field, fieldType = entry[1], entry[2]
            if type(field) ~= 'string' or EVENT_RESERVED[field] or types[field] then
                error(('ecs event %s has an invalid or duplicate field %s (reserved: count, channel, cursor, enabled, def, head, low, readers)'):format(name, tostring(field)), 3)
            end
            fields[i] = field
            types[field], defaults[field], required[field] = parseField(field, fieldType)
        end
    else
        for field, fieldSpec in pairs(spec or {}) do
            if RESERVED[field] then
                error(('ecs %s %s uses reserved field %s (reserved: count, entity, slot, def, version, index, set)'):format(kind, name, field), 3)
            end
            fields[#fields + 1] = field
            ---@type EcsPhases?
            local phaseSet
            types[field], defaults[field], required[field], phaseSet = parseField(field, fieldSpec)
            if phaseSet then
                phases = phases or {}
                phases[field] = phaseSet
            end
        end
        sort(fields)
    end

    options = options or {}
    ---@type string[]
    local parts = { tostring(kind) }
    for i = 1, #fields do
        local field = fields[i]
        ---@type EcsPhases?
        local phaseSet = phases and phases[field]
        parts[#parts + 1] = ('%s:%s:%s%s'):format(field, types[field], tostring(defaults[field]), phaseSet and ':' .. phaseSet.name or '')
    end
    local replicateSpec = options.replicate
    if replicateSpec == true then
        parts[#parts + 1] = 'replicate:all'
    elseif type(replicateSpec) == 'table' then
        ---@type string[]
        local listed = {}
        for i = 1, #replicateSpec do listed[i] = replicateSpec[i] end
        sort(listed)
        parts[#parts + 1] = 'replicate:' .. table.concat(listed, ',')
    end
    local signature = table.concat(parts, '|')

    local existing = defs[name]
    if existing then
        if existing.signature ~= signature then
            error(('ecs %s %s is already defined with other fields'):format(kind, name), 3)
        end
        return existing
    end

    ---@type table<string, boolean>
    local replicated = {}
    if options.replicate == true then
        for i = 1, #fields do replicated[fields[i]] = true end
    elseif type(options.replicate) == 'table' then
        for _, field in pairs(options.replicate --[[@as string[] ]]) do
            if not types[field] then
                error(('ecs %s %s replicates unknown field %s'):format(kind, name, field), 3)
            end
            replicated[field] = true
        end
    end

    ---@type table<string, boolean>
    local indexed = {}
    for _, field in pairs(options.index or {}) do
        if not types[field] then
            error(('ecs %s %s indexes unknown field %s'):format(kind, name, field), 3)
        end
        indexed[field] = true
    end

    ---@type string[], string[]
    local indexFields, requiredFields = {}, {}
    for i = 1, #fields do
        local field = fields[i]
        if indexed[field] then indexFields[#indexFields + 1] = field end
        if required[field] then requiredFields[#requiredFields + 1] = field end
    end

    nextId += 1
    local def = {
        id = nextId,
        kind = kind,
        name = name,
        fields = fields,
        types = types,
        defaults = defaults,
        required = required,
        replicated = replicated,
        indexed = indexed,
        indexFields = indexFields,
        requiredFields = requiredFields,
        track = options.track == true or next(replicated) ~= nil,
        replicates = options.replicate == true or type(options.replicate) == 'table',
        onAdd = options.onAdd,
        onRemove = options.onRemove,
        signature = signature,
        phases = phases,
    }
    defs[nextId] = def
    defs[name] = def
    return def
end

---@class EcsComponent<T> : EcsDef

---@generic T
---@param name `T`
---@param spec table<string, any>
---@param options EcsDefOptions?
---@return EcsComponent<T>
function schema.component(name, spec, options)
    return define('component', name, spec, options)
end

---@param name string
---@param options EcsDefOptions?
---@return EcsDef
function schema.tag(name, options)
    return define('tag', name, nil, options)
end

---@class EcsResource<T> : EcsDef

---@generic T
---@param name `T`
---@param spec table<string, any>
---@param options EcsDefOptions?
---@return EcsResource<T>
function schema.resource(name, spec, options)
    return define('resource', name, spec, options)
end

---@param name string
---@param fields { [1]: string, [2]: EcsFieldType }[]
---@return EcsDef
function schema.event(name, fields)
    return define('event', name, fields, nil)
end

---@param name string
---@param order string[]
---@param transitions table<string, string[]>
---@return EcsPhases
function schema.phases(name, order, transitions)
    if type(name) ~= 'string' or not name:find('^%a[%w_]*%.%u[%w]*$') then
        error(('ecs phases name %s must look like addon.Name'):format(tostring(name)), 2)
    end

    ---@type EcsPhases
    local set = { name = name, names = {}, allowed = {} }
    for i = 1, #order do
        local phase = order[i]
        if type(phase) ~= 'string' or set[phase] ~= nil then
            error(('ecs phases %s has an invalid or duplicate phase %s (reserved: name, names, allowed)'):format(name, tostring(phase)), 2)
        end
        set[phase] = i
        set.names[i] = phase
        set.allowed[i] = {}
    end

    for from, targets in pairs(transitions) do
        local fromId = set[from]
        if mathType(fromId) ~= 'integer' then
            error(('ecs phases %s moves from unknown phase %s'):format(name, tostring(from)), 2)
        end
        for i = 1, #targets do
            local toId = set[targets[i]]
            if mathType(toId) ~= 'integer' then
                error(('ecs phases %s moves to unknown phase %s'):format(name, tostring(targets[i])), 2)
            end
            ---@cast fromId integer
            ---@cast toId integer
            set.allowed[fromId][toId] = true
        end
    end

    phaseSets[set] = true
    return set --[[@as EcsPhases]]
end

---@param nameOrId string | integer
---@return EcsDef?
function schema.get(nameOrId)
    return defs[nameOrId]
end

---@param name string
---@param components table<EcsDef, EcsValues>
function schema.prefab(name, components)
    for def in pairs(components) do
        if def.kind ~= 'component' and def.kind ~= 'tag' then
            error(('ecs prefab %s contains %s %s'):format(name, def.kind, def.name), 2)
        end
    end
    prefabs[name] = components
end

---@param name string
---@param overrides table<EcsDef, EcsValues>?
---@return table<EcsDef, EcsValues>
function schema.resolvePrefab(name, overrides)
    local base = prefabs[name]
    if not base then
        error(('ecs prefab %s is not defined'):format(tostring(name)), 3)
    end

    ---@type table<EcsDef, EcsValues>
    local merged = {}
    for def, values in pairs(base) do
        ---@type EcsValues
        local copy = {}
        for field, value in pairs(values) do copy[field] = value end
        ---@type EcsValues?
        local extra = overrides and overrides[def]
        if extra then
            for field, value in pairs(extra) do copy[field] = value end
        end
        merged[def] = copy
    end
    if overrides then
        for def, values in pairs(overrides) do
            if not merged[def] then merged[def] = values end
        end
    end
    return merged
end

schema.ChildOf = schema.component('core.ChildOf', { parent = 'entity' })
schema.Claimable = schema.component('core.Claimable', { claimedBy = { 'entity', false } })

return schema
