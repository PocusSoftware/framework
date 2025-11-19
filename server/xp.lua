local dbXP = lib.require('server.database.xp')

lib.addCommand('xp', {
    help = 'View your current XP',
}, function(source)
    local money = dbXP.GetPlayerXP(source)
    lib.notify(source, {
        title = 'XP',
        description = ('You have %s'):format(money),
        type = 'success',
    })
end)
