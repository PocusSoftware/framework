local Settings = {}

---@param source integer Player server ID
local function openSettingsMenu(source)
    TriggerClientEvent('settings:openMenu', source)
end

lib.addCommand('settings', {
    help = 'Open the settings menu',
    restricted = false,
}, function(source)
    openSettingsMenu(source)
end)

RegisterNetEvent('settings:recoilToggled', function(enabled)
    local source = source
    TriggerEvent('settings:playerRecoilToggled', source, enabled)
end)

return Settings
