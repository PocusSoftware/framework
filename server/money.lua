local dbMoney = elib.require('server.database.money')

elib.callback.register('pocus_framework:server:getPlayerMoney', function(source)
    return dbMoney.GetPlayerMoney(source)
end)

elib.addCommand('money', {
    help = elib.locale('commands.money.help'),
}, function(source)
    local money = dbMoney.GetPlayerMoney(source)
    elib.notify(source, {
        title = elib.locale('money.title'),
        description = elib.locale('money.balance', money),
        type = 'success',
    })
end)

elib.addCommand('givemoney', {
    help = elib.locale('commands.givemoney.help'),
    restricted = 'group.admin',
    params = {
        {
            name = 'target',
            type = 'playerId',
            help = elib.locale('commands.givemoney.target_help'),
        },
        {
            name = 'amount',
            type = 'number',
            help = elib.locale('commands.givemoney.amount_help'),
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
                title = elib.locale('money.error_title'),
                description = elib.locale('money.invalid_player'),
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
            title = elib.locale('money.given_title'),
            description = elib.locale('money.given', amount, target, money),
            type = 'success',
        })
    end

    elib.notify(target, {
        title = elib.locale('money.received_title'),
        description = elib.locale('money.received', amount, money),
        type = 'success',
    })
end)
