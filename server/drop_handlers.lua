local dbWeapons = require('server.database.weapons')
local dbStats = require('server.database.stats')
local dbSkinmenu = require('server.database.skinmenu')
local dbFunctions = require('server.database.functions')

AddEventHandler('playerDropped', function()
    local src = source
    dbWeapons.OnPlayerDropped(src)
    dbStats.OnPlayerDropped(src)
    dbSkinmenu.OnPlayerDropped(src)
    dbFunctions.OnPlayerDropped(src)
    ClearLicenseCache(src)
end)
