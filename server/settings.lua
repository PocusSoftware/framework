local Settings = {}

RegisterNetEvent('pocus_framework:server:recoilToggled', function(enabled)
    if GetInvokingResource() then return end

    local src = source
    if type(enabled) ~= 'boolean' then return end

    lib.state.set(src, 'recoilEnabled', enabled)
    TriggerEvent('pocus_framework:server:playerRecoilToggled', src, enabled)
end)

---@param playerId number
---@return boolean
function Settings.isRecoilEnabled(playerId)
    local state = lib.state.get(playerId, 'recoilEnabled')
    if state == nil then return true end
    return state
end

return Settings
