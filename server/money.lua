local dbMoney = lib.require('server.database.money')

lib.callback.register('pocus_framework:server:getPlayerMoney', function(source)
    return dbMoney.GetPlayerMoney(source)
end)

lib.addCommand('money', {
    help = lib.locale('commands.money.help'),
}, function(source)
    local money = dbMoney.GetPlayerMoney(source)
    lib.notify(source, {
        title = lib.locale('money.title'),
        description = lib.locale('money.balance', money),
        type = 'success',
    })
end)

lib.addCommand('givemoney', {
    help = lib.locale('commands.givemoney.help'),
    restricted = 'group.admin',
    params = {
        {
            name = 'target',
            type = 'playerId',
            help = lib.locale('commands.givemoney.target_help'),
        },
        {
            name = 'amount',
            type = 'number',
            help = lib.locale('commands.givemoney.amount_help'),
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
            lib.notify(source, {
                title = lib.locale('money.error_title'),
                description = lib.locale('money.invalid_player'),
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
        lib.notify(source, {
            title = lib.locale('money.given_title'),
            description = lib.locale('money.given', amount, target, money),
            type = 'success',
        })
    end

    lib.notify(target, {
        title = lib.locale('money.received_title'),
        description = lib.locale('money.received', amount, money),
        type = 'success',
    })
end)
