local dbXP = require('addons.economy.server.database.xp')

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

lib.addCommand('givexp', {
    help = lib.locale('commands.givexp.help'),
    restricted = true,
    params = {
        {
            name = 'target',
            type = 'playerId',
            help = lib.locale('commands.givexp.target_help'),
        },
        {
            name = 'amount',
            type = 'number',
            help = lib.locale('commands.givexp.amount_help'),
            optional = true,
        },
    },
}, function(source, args)
    ---@type integer
    local target = args.target
    local amount = args.amount or 250

    if not target or not GetPlayerName(target) or not dbXP.AddPlayerXP(target, amount) then
        if source == 0 then
            print(('[ERROR] Invalid player ID: %s'):format(target))
        else
            lib.notify(source, {
                title = lib.locale('xp.error_title'),
                description = lib.locale('xp.invalid_player'),
                type = 'error',
            })
        end
        return
    end

    local xp = dbXP.GetPlayerXP(target)

    if source == 0 then
        print(('[XP] Gave %s XP to player %s (now has %s)'):format(amount, target, xp))
    else
        lib.notify(source, {
            title = lib.locale('xp.given_title'),
            description = lib.locale('xp.given', amount, target, xp),
            type = 'success',
        })
    end
end)
