local dbWeapons = lib.require('server.database.weapons')
local dbStats = lib.require('server.database.stats')
local dbSkinmenu = lib.require('server.database.skinmenu')
local dbFunctions = lib.require('server.database.functions')

AddEventHandler('playerDropped', function()
    local src = source
    dbWeapons.OnPlayerDropped(src)
    dbStats.OnPlayerDropped(src)
    dbSkinmenu.OnPlayerDropped(src)
    dbFunctions.OnPlayerDropped(src)
end)
