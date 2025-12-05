local dbSkinmenu = lib.require('server.database.skinmenu')

RegisterNetEvent('enty_framework:server:saveAppearance', function(appearanceData)
    local source = source
    dbSkinmenu.savePlayerAppearance(source, appearanceData)
end)

lib.callback.register('enty_framework:server:getAppearance',
    function(source)
        local result = dbSkinmenu.loadPlayerAppearance(source, false)
        return result
    end)

lib.callback.register('enty_framework:server:requestAppearance',
    function(
      _,
      license)
        return dbSkinmenu.loadPlayerAppearance(license, true)
    end)

RegisterNetEvent('enty_framework:server:setCustomBucket', function(bucket)
    local src = source
    SetPlayerRoutingBucket(src, bucket)
    SetRoutingBucketEntityLockdownMode(bucket, 'strict')
end)
