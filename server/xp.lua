local dbXP = lib.require('server.database.xp')

lib.addCommand('xp', {
    help = lib.locale('commands.xp.help'),
}, function(source)
    local src = source
    local money = dbXP.GetPlayerXP(src)
    lib.notify(src, {
        title = lib.locale('xp.title'),
        description = lib.locale('xp.balance', money),
        type = 'success',
    })
end)
