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

---Returns whether `source` has the given ACE object.
---@param source integer
---@param object string
---@return boolean
function ace.is(source, object)
    return IsPlayerAceAllowed(tostring(source), object)
end

---Returns all identifiers for `source`.
---@param source integer
---@return string[]
function ace.get(source)
    return GetPlayerIdentifiers(source)
end

---Grants or denies an ACE `object` to `source` by their primary identifier.
---`allow` defaults to `true`; pass `false` to explicitly deny.
---@param source integer
---@param object string
---@param allow? boolean
function ace.set(source, object, allow)
    local identifier = getPrimaryIdentifier(source)
    if not identifier then return end
    local state = (allow == false) and 'deny' or 'allow'
    ExecuteCommand(('add_ace identifier.%s %s %s'):format(identifier, object, state))
end

---Adds or removes `source` from a principal group.
---`add` defaults to `true`; pass `false` to remove.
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
