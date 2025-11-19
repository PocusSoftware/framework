local dbFunctions = lib.require('server.database.functions')
local dbServer = lib.require('server.database.server')

AddEventHandler('playerJoining', function(source, _)
    if not dbFunctions.GetPermanentIdNoAutoInsert(source) then
        dbFunctions.CreatePermanentId(source)
        dbServer.CreatePlayerSkills(source)
        print('Player ' ..
            source ..
            ' has been assigned a permanent ID: ' .. dbFunctions.GetPermanentId(source))
    end
end)
