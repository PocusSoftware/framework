local dbModeData = require('core.server.database.modedata')
local dbSkinmenu = require('core.server.database.skinmenu')
local dbFunctions = require('core.server.database.functions')

AddEventHandler('playerDropped', function()
    local src = source
    lib.hook.emit('player:dropped', src)
    dbModeData.OnPlayerDropped(src)
    dbSkinmenu.OnPlayerDropped(src)
    dbFunctions.OnPlayerDropped(src)
    ClearLicenseCache(src)
end)
