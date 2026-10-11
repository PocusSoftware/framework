local GetInvokingResource = GetInvokingResource
local RegisterNetEvent = RegisterNetEvent
local math_type = math.type
local type = type

local lib = _G.lib
local schemas = require('server.netevents')

local CHECKS <const> = {
    integer = function(value) return math_type(value) == 'integer' end,
    number = function(value) return type(value) == 'number' end,
    string = function(value) return type(value) == 'string' end,
    boolean = function(value) return type(value) == 'boolean' end,
    vector3 = function(value) return type(value) == 'vector3' end,
}

--- Checks a client payload against a schema's fields. Rejects unknown fields too.
---@param fields table<string, string>
---@param payload unknown
---@return boolean ok, string? reason
function lib.validate(fields, payload)
    if type(payload) ~= 'table' then return false, 'payload is not a table' end

    for name, spec in pairs(fields) do
        local isOptional <const> = spec:sub(-1) == '?'
        local kind <const> = isOptional and spec:sub(1, -2) or spec
        local value <const> = payload[name]

        if value == nil then
            if not isOptional then return false, ('missing %s'):format(name) end
        elseif not CHECKS[kind](value) then
            return false, ('%s must be %s'):format(name, kind)
        end
    end

    for name in pairs(payload) do
        if not fields[name] then return false, ('unexpected field %s'):format(tostring(name)) end
    end

    return true
end

-- Typed through the overloads in types/netevents.lua, so no annotations here.
---@diagnostic disable-next-line: duplicate-set-field
function lib.onServer(name, handler)
    local schema <const> = schemas[name]
    assert(schema, ('no schema for net event %s in server/netevents.lua'):format(name))

    for field, spec in pairs(schema.fields) do
        local kind <const> = spec:gsub('%?$', '')
        assert(CHECKS[kind], ('unknown type %s for %s.%s'):format(spec, name, field))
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
