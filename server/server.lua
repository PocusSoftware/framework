local dbFunctions = lib.require('server.database.functions')
local dbServer = lib.require('server.database.server')

AddEventHandler('playerJoining', function(source)
    local src = source
    if not dbFunctions.GetPermanentIdNoAutoInsert(src) then
        dbFunctions.CreatePermanentId(src)
        dbServer.CreatePlayerSkills(src)
        print('Player ' ..
            src ..
            ' has been assigned a permanent ID: ' .. dbFunctions.GetPermanentId(src))
    end
end)

local function LoadBasePlatform()
    local hash = Config.Safezone.modelHash
    local x, y, z = Config.Safezone.coords.x, Config.Safezone.coords.y, Config.Safezone.coords.z
    CreateObjectNoOffset(hash, x, y, z, false, true, false)
    print('Base platform loaded at safezone coordinates.')
end

AddEventHandler('onResourceStart', function(resourceName)
    if GetCurrentResourceName() ~= resourceName then return end
    LoadBasePlatform()
end)

