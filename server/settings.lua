local Settings = {}

lib.addCommand('settings', {
    help = 'Open the settings menu',
    restricted = false,
}, function(source)
    TriggerClientEvent('settings:openMenu', source)
end)

RegisterNetEvent('settings:recoilToggled', function(enabled)
    local source = source
    TriggerEvent('settings:playerRecoilToggled', source, enabled)
end)

return Settings
