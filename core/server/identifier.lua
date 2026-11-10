local identity = require('core.server.identity')

local DoesPlayerExist = DoesPlayerExist
local tostring = tostring

AddEventHandler('playerJoining', function()
    local src = source
    identity.track(src)

    local permanentId, created = identity.ensurePermanentId(src)
    if not permanentId then
        print('Player ' .. src .. ' failed to get permanent ID')
        return
    end

    if created then
        lib.hook.emit('player:created', src)
        print('Player ' .. src .. ' has been assigned a permanent ID: ' .. permanentId)
    end

    lib.emitClient(-1, lib.CLIENT_EVENT.PLAYER_IDENTIFIED, { serverId = src, permanentId = permanentId })
end)

lib.setPlayerIdResolver(function(id)
    local src = identity.getSourceFromPermanentId(id)
    if src and DoesPlayerExist(tostring(src)) then return src end
end)

lib.addCommand('id', {
    help = lib.locale('commands.id.help'),
}, function(source)
    lib.notify(source, {
        title = lib.locale('identifier.title'),
        description = lib.locale('identifier.summary', identity.getPermanentId(source), source),
        type = 'success',
    })
end)

AddEventHandler('onResourceStart', function(resourceName)
    if resourceName ~= lib.cache.resource then return end

    local allPlayers = GetPlayers()
    for i = 1, #allPlayers do
        identity.track(allPlayers[i])
    end
end)
