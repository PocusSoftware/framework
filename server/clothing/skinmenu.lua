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

lib.onServer('pocus_framework:server:setCustomBucket', function(src, payload)
    local bucket <const> = payload.bucket
    if games.getFromPlayer(src) then return end
    if bucket ~= 1 and bucket ~= (src + 10) then return end
    SetPlayerRoutingBucket(src, bucket)
    SetRoutingBucketEntityLockdownMode(bucket, 'strict')
end)
