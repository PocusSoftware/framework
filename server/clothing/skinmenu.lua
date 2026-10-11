local dbSkinmenu = require('server.database.skinmenu')
local games = require('server.gamemodes.games')

lib.onServer(lib.SERVER_EVENT.SAVE_APPEARANCE, function(src, payload)
    local sanitized = Clothing.SanitizeAppearance(payload.appearance)
    if not sanitized then return end
    dbSkinmenu.savePlayerAppearance(src, sanitized)
end)

lib.callback.register(lib.CALLBACK.GET_APPEARANCE,
    function(source)
        local result = dbSkinmenu.loadPlayerAppearance(source, false)
        return result
    end)

lib.onServer(lib.SERVER_EVENT.SET_CUSTOM_BUCKET, function(src, payload)
    local bucket <const> = payload.bucket
    if games.getFromPlayer(src) then return end
    if bucket ~= 1 and bucket ~= (src + 10) then return end
    SetPlayerRoutingBucket(src, bucket)
    SetRoutingBucketEntityLockdownMode(bucket, 'strict')
end)
