local Settings = {}

lib.onServer('pocus_framework:server:recoilToggled', function(src, payload)
    lib.state.set(src, 'recoilEnabled', payload.enabled)
    TriggerEvent('pocus_framework:server:playerRecoilToggled', src, payload.enabled)
end)

---@param playerId number
---@return boolean
function Settings.isRecoilEnabled(playerId)
    local state = lib.state.get(playerId, 'recoilEnabled')
    if state == nil then return true end
    return state
end

return Settings
