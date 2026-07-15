local players = {}
local dbFunctions = elib.require('server.database.functions')

AddEventHandler('playerJoining', function()
    local src = source
    local license = GetPlayerIdentifierByType(src, 'license')
    if license then
        players[license] = src
    end
end)

AddEventHandler('playerDropped', function()
    local src = source
    local license = GetPlayerIdentifierByType(src, 'license')
    if license then
        players[license] = nil
    end
end)

---@param license string|nil
---@return number|false
function GetPlayerByIdentifier(license)
    if not license then return false end
    return players[license] or false
end

elib.addCommand('id', {
    help = 'Get your permanent id',
}, function(source)
    local id = dbFunctions.GetPermanentId(source)
    local license = GetLicense(tostring(source))
    local srcid = GetPlayerByIdentifier(license)

    elib.notify(source, {
        title = 'Identifier',
        description = ('[%s] Permanent id: %s\n\n Source from id: %s'):format(
            source, id, srcid),
        type = 'success',
    })
end)

AddEventHandler('onResourceStart', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then return end

    for _, player in pairs(GetPlayers()) do
        local license = GetPlayerIdentifierByType(player, 'license')
        if license then
            players[license] = player
        end
    end
end)
