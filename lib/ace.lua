if not elib.isServer then return end

local IsPlayerAceAllowed = IsPlayerAceAllowed
local GetPlayerIdentifiers = GetPlayerIdentifiers
local ExecuteCommand = ExecuteCommand
local tostring = tostring

---@param source integer
---@return string|nil
local function getPrimaryIdentifier(source)
    local identifiers = GetPlayerIdentifiers(source)
    return identifiers and identifiers[1]
end

local ace = {}

---@param source integer
---@param object string
---@return boolean
function ace.is(source, object)
    return IsPlayerAceAllowed(tostring(source), object)
end

---@param source integer
---@return string[]
function ace.get(source)
    return GetPlayerIdentifiers(source)
end

---@param source integer
---@param object string
---@param allow? boolean
function ace.set(source, object, allow)
    local identifier = getPrimaryIdentifier(source)
    if not identifier then return end
    local state = (allow == false) and 'deny' or 'allow'
    ExecuteCommand(('add_ace identifier.%s %s %s'):format(identifier, object, state))
end

---@param source integer
---@param group string
---@param add? boolean
function ace.setPrincipal(source, group, add)
    local identifier = getPrimaryIdentifier(source)
    if not identifier then return end
    local action = (add == false) and 'remove_principal' or 'add_principal'
    ExecuteCommand(('%s identifier.%s %s'):format(action, identifier, group))
end

elib.ace = ace
