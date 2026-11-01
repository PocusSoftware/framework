local GetInvokingResource = GetInvokingResource
local RegisterNetEvent = RegisterNetEvent
local math_type = math.type
local select = select
local type = type

local lib = _G.lib
local schemas = require('core.shared.netevents')

local CHECKS <const> = {
    integer = function(value) return math_type(value) == 'integer' end,
    number = function(value) return type(value) == 'number' end,
    string = function(value) return type(value) == 'string' end,
    boolean = function(value) return type(value) == 'boolean' end,
    vector3 = function(value) return type(value) == 'vector3' end,
    vector4 = function(value) return type(value) == 'vector4' end,
    table = function(value) return type(value) == 'table' end,
}

--- Splits a type like 'string|number?' into its kinds and whether it is optional.
---@param spec string
---@return string[] kinds, boolean isOptional
local function parseSpec(spec)
    local isOptional <const> = spec:sub(-1) == '?'
    local kinds = {}
    for kind in (isOptional and spec:sub(1, -2) or spec):gmatch('[^|]+') do
        kinds[#kinds + 1] = kind
    end
    return kinds, isOptional
end

--- Errors when a schema uses a type CHECKS doesn't know, so typos fail at load.
---@param schema string|table
---@param path string
local function assertSchema(schema, path)
    if type(schema) == 'table' then
        for field, fieldSchema in pairs(schema) do assertSchema(fieldSchema, ('%s.%s'):format(path, field)) end
        return
    end

    for _, kind in ipairs((parseSpec(schema))) do
        assert(CHECKS[kind], ('unknown type %s at %s'):format(schema, path))
    end
end

--- Checks a value against a schema: a type string like 'string|number?', or a table of
--- fields describing an object (nested tables allowed, unknown fields rejected).
---@param value unknown
---@param schema string|table
---@param path? string name of the value in the error message, default 'value'
---@return boolean ok, string? reason
function lib.validate(value, schema, path)
    path = path or 'value'

    if type(schema) == 'string' then
        local kinds <const>, isOptional <const> = parseSpec(schema)
        if value == nil then
            return isOptional, not isOptional and ('missing %s'):format(path) or nil
        end
        for _, kind in ipairs(kinds) do
            if CHECKS[kind](value) then return true end
        end
        return false, ('%s must be %s'):format(path, schema)
    end

    if type(value) ~= 'table' then return false, ('%s must be a table'):format(path) end

    for field, fieldSchema in pairs(schema) do
        local ok <const>, reason <const> = lib.validate(value[field], fieldSchema, ('%s.%s'):format(path, field))
        if not ok then return false, reason end
    end

    for field in pairs(value) do
        if schema[field] == nil then return false, ('unexpected field %s.%s'):format(path, tostring(field)) end
    end

    return true
end

--- Section entries by wire name, so lookups don't scan the schema on every send.
---@type table<string, table<string, table>>
local byName = { server = {}, client = {}, callbacks = {} }

local ENUMS <const> = { server = 'SERVER_EVENT', client = 'CLIENT_EVENT', callbacks = 'CALLBACK' }

--- Registers net events and callbacks in the format of core/shared/netevents.lua and adds
--- their keys to lib.SERVER_EVENT, lib.CLIENT_EVENT and lib.CALLBACK. Addons call this
--- through their `netevents = true` flag. A key or wire name that already exists errors,
--- before anything of the schema is registered.
---@param schemas { server?: table, client?: table, callbacks?: table }
function lib.defineNetEvents(schemas)
    for sectionName, section in pairs(schemas) do
        local index = assert(byName[sectionName], ('unknown net event section %s'):format(sectionName))
        local enum = lib[ENUMS[sectionName]]
        for key, entry in pairs(section) do
            assertSchema(entry.payload or {}, key)
            assert(not index[entry.name], ('net event %s is defined twice'):format(entry.name))
            assert(not enum or not enum[key], ('net event key %s is defined twice'):format(key))
        end
    end

    for sectionName, section in pairs(schemas) do
        local index = byName[sectionName]
        local enumName = ENUMS[sectionName]
        local enum = lib[enumName] or {}
        lib[enumName] = enum
        for key, entry in pairs(section) do
            index[entry.name] = entry
            enum[key] = entry.name
        end
    end
end

-- Core's own enums come from the generated lib/shared/netnames.lua, loaded after this file.
for sectionName, section in pairs(schemas) do
    for key, entry in pairs(section) do
        assertSchema(entry.payload or {}, key)
        byName[sectionName][entry.name] = entry
    end
end

---@param section 'server'|'client'|'callbacks'
---@param name string
---@return table
local function entryFor(section, name)
    local entry <const> = byName[section][name]
    if not entry then error(('no schema for %s (%s)'):format(name, section), 3) end
    return entry
end

--- Returns the argument check for a server callback. Arguments are packed into an object
--- by their schema names, so errors read like `args.weaponHash must be string`.
---@param name string
---@return fun(...): boolean, string?
function lib.callbackValidator(name)
    local entry <const> = entryFor('callbacks', name)
    local argSchema = {}
    for i = 1, #entry.args do argSchema[entry.args[i][1]] = entry.args[i][2] end
    assertSchema(argSchema, name)

    return function(...)
        if select('#', ...) > #entry.args then return false, 'too many arguments' end

        local args = {}
        for i = 1, #entry.args do args[entry.args[i][1]] = (select(i, ...)) end
        return lib.validate(args, argSchema, 'args')
    end
end

-- The four functions below are typed through the overloads in types/netevents.lua,
-- so they carry no annotations here.
if lib.isServer then
    local TriggerClientEvent = TriggerClientEvent

    ---@diagnostic disable-next-line: duplicate-set-field
    function lib.onServer(name, handler)
        local entry <const> = entryFor('server', name)

        RegisterNetEvent(name, function(payload)
            if GetInvokingResource() then return end
            local src <const> = source

            local ok <const>, reason <const> = lib.validate(payload, entry.payload, 'payload')
            if not ok then
                print(('^3[netevent] rejected %s from %s: %s^7'):format(name, src, reason))
                return
            end

            handler(src, payload)
        end)
    end

    --- The server is trusted, so a bad payload is a bug: fail loudly here instead of
    --- letting the client drop it quietly.
    ---@diagnostic disable-next-line: duplicate-set-field
    function lib.emitClient(target, name, payload)
        local entry <const> = entryFor('client', name)
        local ok <const>, reason <const> = lib.validate(payload, entry.payload, 'payload')
        if not ok then error(('[netevent] %s: %s'):format(name, reason), 2) end

        TriggerClientEvent(name, target, payload)
    end
else
    local TriggerServerEvent = TriggerServerEvent

    ---@diagnostic disable-next-line: duplicate-set-field
    function lib.onClient(name, handler)
        entryFor('client', name)

        RegisterNetEvent(name, function(payload)
            if GetInvokingResource() then return end
            handler(payload)
        end)
    end

    ---@diagnostic disable-next-line: duplicate-set-field
    function lib.emitServer(name, payload)
        entryFor('server', name)
        TriggerServerEvent(name, payload)
    end
end
