local dbXP = elib.require('server.database.xp')

elib.addCommand('xp', {
    help = elib.locale('commands.xp.help'),
}, function(source)
    local src = source
    local money = dbXP.GetPlayerXP(src)
    elib.notify(src, {
        title = elib.locale('xp.title'),
        description = elib.locale('xp.balance', money),
        type = 'success',
    })
end)
