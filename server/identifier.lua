local players = {}
local dbFunctions = lib.require('server.database.functions')

AddEventHandler('playerJoining', function(source)
    local src = source
    local license = GetPlayerIdentifierByType(src, 'license')
    if license then
        players[license] = src
    end
end)

AddEventHandler('playerDropped', function(source)
    local src = source
    for license, player in pairs(players) do
        if player == src then
            players[license] = nil
            break
        end
    end
end)

function GetPlayerByIdentifier(license)
    return players[license] or false
end

lib.addCommand('id', {
    help = 'Get your permanent id',
}, function(source)
    local id = dbFunctions.GetPermanentId(source)
    local srcid = GetPlayerByIdentifier(GetLicense(source))
    lib.notify(source, {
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
