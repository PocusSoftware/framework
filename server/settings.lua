local Settings = {}

RegisterNetEvent('settings:recoilToggled', function(enabled)
    local source = source
    TriggerEvent('settings:playerRecoilToggled', source, enabled)
end)

return Settings
