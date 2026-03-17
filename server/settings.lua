local Settings = {}

---@type table<number, boolean>
local playerRecoilState = {}

RegisterNetEvent('pocus_framework:server:recoilToggled', function(enabled)
    if GetInvokingResource() then return end

    local src = source
    if type(enabled) ~= 'boolean' then return end

    playerRecoilState[src] = enabled
    TriggerEvent('pocus_framework:server:playerRecoilToggled', src, enabled)
end)

AddEventHandler('playerDropped', function()
    playerRecoilState[source] = nil
end)

---@param playerId number
---@return boolean
function Settings.isRecoilEnabled(playerId)
    local state = playerRecoilState[playerId]
    if state == nil then return true end
    return state
end

return Settings
