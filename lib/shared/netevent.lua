local Citizen = Citizen
local GetInvokingResource = GetInvokingResource
local RegisterNetEvent = RegisterNetEvent
local math_type = math.type
local select = select
local type = type

local lib = _G.lib

local CHECKS <const> = {
    integer = function(value) return math_type(value) == 'integer' end,
    number = function(value) return type(value) == 'number' and value > -math.huge and value < math.huge end,
    string = function(value) return type(value) == 'string' end,
    boolean = function(value) return type(value) == 'boolean' end,
    vector3 = function(value) return type(value) == 'vector3' end,
    vector4 = function(value) return type(value) == 'vector4' end,
    table = function(value) return type(value) == 'table' end,
}

---@param spec string
---@return string[] kinds, boolean isOptional
local function parseSpec(spec)
    local isOptional <const> = spec:sub(-1) == '?'
    ---@type string[]
    local kinds = {}
    for kind in (isOptional and spec:sub(1, -2) or spec):gmatch('[^|]+') do
        kinds[#kinds + 1] = kind
    end
    return kinds, isOptional
end

---@param schema string|table<string, string|table>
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

---@param value any
---@param schema string|table<string, string|table>
---@param path? string name of the value in the error message, default 'value'
---@return boolean ok, string? reason
function lib.validate(value, schema, path)
    path = path or 'value'

    if type(schema) == 'string' then
        ---@type string[]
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

    ---@cast value table<string, any>
    for field in pairs(value) do
        if schema[field] == nil then return false, ('unexpected field in %s'):format(path) end
    end

    return true
end

---@type table<string, table<string, table>>
local byName = { server = {}, client = {}, callbacks = {} }

---@type table<string, string>
local ENUMS <const> = { server = 'SERVER_EVENT', client = 'CLIENT_EVENT', callbacks = 'CALLBACK' }

---@diagnostic disable-next-line: missing-fields
_G.lib.SERVER_EVENT = {} --[[@as ServerEventNames]]
---@diagnostic disable-next-line: missing-fields
_G.lib.CLIENT_EVENT = {} --[[@as ClientEventNames]]
---@diagnostic disable-next-line: missing-fields
_G.lib.CALLBACK = {} --[[@as CallbackNames]]

---@class NetDefinition
---@field name string
---@field payload? table<string, string|table>
---@field args? string[][]
---@field returns? string

---@alias NetDefinitions table<string, table<string, NetDefinition>>
---@param defs NetDefinitions
function lib.defineNetEvents(defs)
    for sectionName, section in pairs(defs) do
        local index = assert(byName[sectionName], ('unknown net event section %s'):format(sectionName))
        local enum = lib[ENUMS[sectionName]] --[[@as table<string, string>]]
        for key, entry in pairs(section) do
            assertSchema(entry.payload or {}, key)
            assert(not index[entry.name], ('net event %s is defined twice'):format(entry.name))
            assert(not enum or not enum[key], ('net event key %s is defined twice'):format(key))
        end
    end

    local enums = lib --[[@as table<string, table<string, string>>]]
    for sectionName, section in pairs(defs) do
        local index = byName[sectionName]
        local enumName = ENUMS[sectionName]
        ---@type table<string, string>
        local enum = enums[enumName] or {}
        enums[enumName] = enum
        for key, entry in pairs(section) do
            index[entry.name] = entry
            enum[key] = entry.name
        end
    end
end

---@param section 'server'|'client'|'callbacks'
---@param name string
---@return NetDefinition
local function entryFor(section, name)
    local entry <const> = byName[section][name]
    if not entry then error(('no schema for %s (%s)'):format(name, section), 3) end
    return entry
end

---@param name string
---@return fun(...): boolean, string?
function lib.callbackValidator(name)
    local entry <const> = entryFor('callbacks', name)
    ---@type table<string, string>
    local argSchema = {}
    for i = 1, #entry.args do argSchema[entry.args[i][1]] = entry.args[i][2] end
    assertSchema(argSchema, name)

    return function(...)
        if select('#', ...) > #entry.args then return false, 'too many arguments' end

        ---@type table<string, any>
        local args = {}
        for i = 1, #entry.args do args[entry.args[i][1]] = (select(i, ...)) end
        return lib.validate(args, argSchema, 'args')
    end
end

if lib.isServer then
    local TriggerClientEvent = TriggerClientEvent

    ---@param name string
    ---@param handler fun(src: integer, payload: table)
    ---@diagnostic disable-next-line: duplicate-set-field
    function lib.onServer(name, handler)
        local entry <const> = entryFor('server', name)

        local accept = lib.requestBudget(32)
        RegisterNetEvent(name, function(payload, ...)
            if GetInvokingResource() then return end
            local src <const> = source
            if not accept(src) or select('#', ...) > 0 then return end

            local ok <const>, reason <const> = lib.validate(payload, entry.payload, 'payload')
            if not ok then
                Citizen.Trace(('^3[netevent] rejected %s from %s: %s^7\n'):format(name, src, reason))
                return
            end

            handler(src, payload)
        end)
    end

    ---@param target integer|string
    ---@param name string
    ---@param payload table?
    ---@diagnostic disable-next-line: duplicate-set-field
    function lib.emitClient(target, name, payload)
        local entry <const> = entryFor('client', name)
        local ok <const>, reason <const> = lib.validate(payload, entry.payload, 'payload')
        if not ok then error(('[netevent] %s: %s'):format(name, reason), 2) end

        TriggerClientEvent(name, target --[[@as integer]], payload)
    end
else
    local TriggerServerEvent = TriggerServerEvent

    ---@param name string
    ---@param handler fun(payload: table)
    ---@diagnostic disable-next-line: duplicate-set-field
    function lib.onClient(name, handler)
        entryFor('client', name)

        RegisterNetEvent(name, function(payload)
            if GetInvokingResource() then return end
            handler(payload)
        end)
    end

    ---@param name string
    ---@param payload table?
    ---@diagnostic disable-next-line: duplicate-set-field
    function lib.emitServer(name, payload)
        entryFor('server', name)
        TriggerServerEvent(name, payload)
    end
end
