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
