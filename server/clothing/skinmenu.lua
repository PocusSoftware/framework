local dbSkinmenu = lib.require('server.database.skinmenu')

RegisterNetEvent('enty_framework:server:saveAppearance', function(appearanceData)
    if GetInvokingResource() then return end
    local source = source
    if type(appearanceData) ~= 'table' then return end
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
    if GetInvokingResource() then return end
    local src = source
    if type(bucket) ~= 'number' then return end
    -- Only allow the two expected bucket values: player's own source+10, or 1
    if bucket ~= 1 and bucket ~= (src + 10) then return end
    SetPlayerRoutingBucket(src, bucket)
    SetRoutingBucketEntityLockdownMode(bucket, 'strict')
end)
