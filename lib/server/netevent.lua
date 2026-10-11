local GetInvokingResource = GetInvokingResource
local RegisterNetEvent = RegisterNetEvent
local math_type = math.type
local select = select
local type = type

local lib = _G.lib
local schemas = require('server.netevents')

local CHECKS <const> = {
    integer = function(value) return math_type(value) == 'integer' end,
    number = function(value) return type(value) == 'number' end,
    string = function(value) return type(value) == 'string' end,
    boolean = function(value) return type(value) == 'boolean' end,
    vector3 = function(value) return type(value) == 'vector3' end,
    table = function(value) return type(value) == 'table' end,
}

--- Splits a spec like 'string|number?' into its kinds and whether it is optional.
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

---@param spec string
---@param where string
local function assertKnownSpec(spec, where)
    for _, kind in ipairs((parseSpec(spec))) do
        assert(CHECKS[kind], ('unknown type %s for %s'):format(spec, where))
    end
end

---@param spec string
---@param value unknown
---@return boolean
local function matches(spec, value)
    local kinds <const>, isOptional <const> = parseSpec(spec)
    if value == nil then return isOptional end

    for _, kind in ipairs(kinds) do
        if CHECKS[kind](value) then return true end
    end
    return false
end

--- Checks a client payload against a schema's fields. Rejects unknown fields too.
---@param fields table<string, string>
---@param payload unknown
---@return boolean ok, string? reason
function lib.validate(fields, payload)
    if type(payload) ~= 'table' then return false, 'payload is not a table' end

    for name, spec in pairs(fields) do
        if not matches(spec, payload[name]) then
            return false, payload[name] == nil and ('missing %s'):format(name) or ('%s must be %s'):format(name, spec)
        end
    end

    for name in pairs(payload) do
        if not fields[name] then return false, ('unexpected field %s'):format(tostring(name)) end
    end

    return true
end

--- Returns the argument check for a server callback in server/netevents.lua.
--- Errors at registration when the callback has no schema or uses an unknown type.
---@param name string
---@return fun(...): boolean, string?
function lib.callbackValidator(name)
    local schema <const> = schemas.callbacks[name]
    assert(schema, ('no schema for callback %s in server/netevents.lua'):format(name))

    local args <const> = schema.args
    for i = 1, #args do assertKnownSpec(args[i][2], ('%s arg %s'):format(name, args[i][1])) end

    return function(...)
        if select('#', ...) > #args then return false, 'too many arguments' end

        for i = 1, #args do
            local argName <const>, spec <const> = args[i][1], args[i][2]
            if not matches(spec, (select(i, ...))) then
                return false, ('%s must be %s'):format(argName, spec)
            end
        end

        return true
    end
end

-- Typed through the overloads in types/netevents.lua, so no annotations here.
---@diagnostic disable-next-line: duplicate-set-field
function lib.onServer(name, handler)
    local schema <const> = schemas.events[name]
    assert(schema, ('no schema for net event %s in server/netevents.lua'):format(name))

    for field, spec in pairs(schema.fields) do
        assertKnownSpec(spec, ('%s.%s'):format(name, field))
    end

    RegisterNetEvent(name, function(payload)
        if GetInvokingResource() then return end
        local src <const> = source

        local ok <const>, reason <const> = lib.validate(schema.fields, payload)
        if not ok then
            print(('^3[netevent] rejected %s from %s: %s^7'):format(name, src, reason))
            return
        end

        handler(src, payload)
    end)
end
