local dbMoney = elib.require('server.database.money')

elib.callback.register('pocus_framework:server:getPlayerMoney', function(source)
    return dbMoney.GetPlayerMoney(source)
end)

elib.addCommand('money', {
    help = 'View your money',
}, function(source)
    local money = dbMoney.GetPlayerMoney(source)
    elib.notify(source, {
        title = 'Money',
        description = ('You have $%s'):format(money),
        type = 'success',
    })
end)

elib.addCommand('givemoney', {
    help = 'Give money to a player',
    restricted = 'group.admin',
    params = {
        {
            name = 'target',
            type = 'playerId',
            help = 'Target player ID',
        },
        {
            name = 'amount',
            type = 'number',
            help = 'Amount of money to give',
            optional = true,
        },
    },
}, function(source, args)
    local target = args.target
    local amount = args.amount or 10000

    if not target or not GetPlayerName(target) then
        if source == 0 then
            print(('[ERROR] Invalid player ID: %s'):format(target))
        else
            elib.notify(source, {
                title = 'Error',
                description = 'Invalid player ID',
                type = 'error',
            })
        end
        return
    end

    dbMoney.AddPlayerMoney(target, amount)
    local money = dbMoney.GetPlayerMoney(target)

    if source == 0 then
        print(('[Money] Gave $%s to player %s (now has $%s)'):format(amount, target, money))
    else
        elib.notify(source, {
            title = 'Money Given',
            description = ('Gave $%s to player %s (now has $%s)'):format(amount, target, money),
            type = 'success',
        })
    end

    elib.notify(target, {
        title = 'Money Received',
        description = ('You received $%s (now have $%s)'):format(amount, money),
        type = 'success',
    })
end)
