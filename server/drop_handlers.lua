local dbWeapons = elib.require('server.database.weapons')
local dbStats = elib.require('server.database.stats')
local dbSkinmenu = elib.require('server.database.skinmenu')
local dbFunctions = elib.require('server.database.functions')

AddEventHandler('playerDropped', function()
    local src = source
    dbWeapons.OnPlayerDropped(src)
    dbStats.OnPlayerDropped(src)
    dbSkinmenu.OnPlayerDropped(src)
    dbFunctions.OnPlayerDropped(src)
end)
