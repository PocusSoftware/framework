local dbMoney = lib.require('server.database.money')

lib.callback.register('enty_framework:server:getPlayerMoney', function(source)
    return dbMoney.GetPlayerMoney(source)
end)

lib.addCommand('money', {
    help = 'View your money',
}, function(source)
    local money = dbMoney.GetPlayerMoney(source)
    lib.notify(source, {
        title = 'Money',
        description = ('You have $%s'):format(money),
        type = 'success',
    })
end)

lib.addCommand('givemoney', {
    help = 'Give yourself money for testing',
    restricted = 'group.admin',
}, function(source)
    dbMoney.AddPlayerMoney(source, 10000)
    local money = dbMoney.GetPlayerMoney(source)
    lib.notify(source, {
        title = 'Money Added',
        description = ('You now have $%s'):format(money),
        type = 'success',
    })
end)
