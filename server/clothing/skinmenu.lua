local dbSkinmenu = require('server.database.skinmenu')
local games = require('server.gamemodes.games')

RegisterNetEvent('pocus_framework:server:saveAppearance', function(appearanceData)
    if GetInvokingResource() then return end
    local source = source
    local sanitized = Clothing.SanitizeAppearance(appearanceData)
    if not sanitized then return end
    dbSkinmenu.savePlayerAppearance(source, sanitized)
end)

lib.callback.register('pocus_framework:server:getAppearance',
    function(source)
        local result = dbSkinmenu.loadPlayerAppearance(source, false)
        return result
    end)

RegisterNetEvent('pocus_framework:server:setCustomBucket', function(bucket)
    if GetInvokingResource() then return end
    local src = source
    if type(bucket) ~= 'number' then return end
    if games.getFromPlayer(src) then return end
    if bucket ~= 1 and bucket ~= (src + 10) then return end
    SetPlayerRoutingBucket(src, bucket)
    SetRoutingBucketEntityLockdownMode(bucket, 'strict')
end)
