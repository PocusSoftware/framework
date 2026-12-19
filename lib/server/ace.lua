local IsPlayerAceAllowed = IsPlayerAceAllowed
local GetPlayerIdentifiers = GetPlayerIdentifiers
local ExecuteCommand = ExecuteCommand
local tostring = tostring

local lib = _G.lib
---@class PocusAce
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
function ace.set(source, object)
    ExecuteCommand(('add_ace player.%s %s allow'):format(source, object))
end

---@param source integer
---@param object string
function ace.remove(source, object)
    ExecuteCommand(('remove_ace player.%s %s allow'):format(source, object))
end

---@param source integer
---@param group string
function ace.addPrincipal(source, group)
    ExecuteCommand(('add_principal player.%s %s'):format(source, group))
end

---@param source integer
---@param group string
function ace.removePrincipal(source, group)
    ExecuteCommand(('remove_principal player.%s %s'):format(source, group))
end

lib.ace = ace
