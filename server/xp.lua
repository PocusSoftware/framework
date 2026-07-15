local dbXP = elib.require('server.database.xp')

elib.addCommand('xp', {
    help = 'View your current XP',
}, function(source)
    local src = source
    local money = dbXP.GetPlayerXP(src)
    elib.notify(src, {
        title = 'XP',
        description = ('You have %s'):format(money),
        type = 'success',
    })
end)
