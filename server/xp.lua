local dbXP = require('server.database.xp')

lib.addCommand('xp', {
    help = lib.locale('commands.xp.help'),
}, function(source)
    local xp = dbXP.GetPlayerXP(source)
    lib.notify(source, {
        title = lib.locale('xp.title'),
        description = lib.locale('xp.balance', dbXP.GetLevel(xp).level, xp),
        type = 'success',
    })
end)
