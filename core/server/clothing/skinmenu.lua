local Clothing = require('core.shared.clothing')
local dbSkinmenu = require('core.server.database.skinmenu')
local games = require('core.server.gamemodes.games')
local buckets = require('core.server.gamemodes.buckets')

lib.onServer(lib.SERVER_EVENT.SAVE_APPEARANCE, function(src, payload)
    local sanitized = Clothing.SanitizeAppearance(payload.appearance)
    if not sanitized then return end
    if not dbSkinmenu.savePlayerAppearance(src, sanitized) then return end
    lib.notify(src, {
        title = lib.locale('skinmenu.success_title'),
        description = lib.locale('skinmenu.success'),
        type = 'success',
    })
end)

lib.callback.register(lib.CALLBACK.GET_APPEARANCE,
    function(source)
        return dbSkinmenu.loadPlayerAppearance(source)
    end)

lib.onServer(lib.SERVER_EVENT.SET_CUSTOM_BUCKET, function(src, payload)
    local bucket <const> = math.floor(payload.bucket)
    if games.getFromPlayer(src) then return end
    if bucket ~= 0 and bucket ~= buckets.forPlayer(src) then return end
    SetPlayerRoutingBucket(tostring(src), bucket)
    if bucket ~= 0 then
        SetRoutingBucketEntityLockdownMode(bucket, 'strict')
    end
end)
