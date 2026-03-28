local dbSkinmenu = elib.require('server.database.skinmenu')

RegisterNetEvent('pocus_framework:server:saveAppearance', function(appearanceData)
    if GetInvokingResource() then return end
    local source = source
    if type(appearanceData) ~= 'table' then return end
    dbSkinmenu.savePlayerAppearance(source, appearanceData)
end)

elib.callback.register('pocus_framework:server:getAppearance',
    function(source)
        local result = dbSkinmenu.loadPlayerAppearance(source, false)
        return result
    end)

elib.callback.register('pocus_framework:server:requestAppearance',
    function(
      _,
      license)
        return dbSkinmenu.loadPlayerAppearance(license, true)
    end)

RegisterNetEvent('pocus_framework:server:setCustomBucket', function(bucket)
    if GetInvokingResource() then return end
    local src = source
    if type(bucket) ~= 'number' then return end
    if bucket ~= 1 and bucket ~= (src + 10) then return end
    SetPlayerRoutingBucket(src, bucket)
    SetRoutingBucketEntityLockdownMode(bucket, 'strict')
end)
