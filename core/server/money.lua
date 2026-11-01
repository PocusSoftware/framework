local config = require('core.server.config')
local dbMoney = require('core.server.database.money')
local dbXP = require('core.server.database.xp')
local games = require('core.server.gamemodes.games')

local SHOP_ECONOMY <const> = config.ShopEconomy

--- The wallet of the player's current mode. The lobby has none.
---@param source integer
---@return string? nil outside of a game or when the mode has no wallet
local function getActiveWallet(source)
    local gameId = games.getFromPlayer(source)
    if gameId == nil then return nil end

    return games.getMode(gameId)?.economy
end

lib.onServer(lib.SERVER_EVENT.PLAYER_SPAWNED, function(src)
    local wallet = getActiveWallet(src)
    lib.emitClient(src, lib.CLIENT_EVENT.WALLET_CHANGED, {
        wallet = wallet,
        money = wallet and dbMoney.GetPlayerMoney(src, wallet),
    })
    dbXP.SyncPlayerXP(src)
end)

lib.callback.register(lib.CALLBACK.GET_PLAYER_MONEY, function(source, wallet)
    return dbMoney.GetPlayerMoney(source, wallet)
end)

lib.addCommand('money', {
    help = lib.locale('commands.money.help'),
    params = {
        {
            name = 'wallet',
            type = 'string',
            help = lib.locale('commands.money.wallet_help'),
            optional = true,
        },
    },
}, function(source, args)
    local wallet = args.wallet or getActiveWallet(source)
    local money = wallet and dbMoney.GetPlayerMoney(source, wallet)
    if not money then
        lib.notify(source, {
            title = lib.locale('money.title'),
            description = lib.locale('money.no_wallet'),
            type = 'error',
        })
        return
    end

    lib.notify(source, {
        title = lib.locale('money.title'),
        description = lib.locale('money.balance', money, wallet),
        type = 'success',
    })
end)

lib.addCommand('givemoney', {
    help = lib.locale('commands.givemoney.help'),
    restricted = true,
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
        {
            name = 'wallet',
            type = 'string',
            help = lib.locale('commands.givemoney.wallet_help'),
            optional = true,
        },
    },
}, function(source, args)
    local target = args.target
    local amount = args.amount or 10000
    local wallet = args.wallet or SHOP_ECONOMY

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

    if not dbMoney.AddPlayerMoney(target, wallet, amount) then
        if source == 0 then
            print(('[ERROR] Unknown wallet: %s'):format(wallet))
        else
            lib.notify(source, {
                title = lib.locale('money.error_title'),
                description = lib.locale('money.invalid_wallet', wallet),
                type = 'error',
            })
        end
        return
    end

    local money = dbMoney.GetPlayerMoney(target, wallet)

    if source == 0 then
        print(('[Money] Gave $%s (%s) to player %s (now has $%s)'):format(amount, wallet, target, money))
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
