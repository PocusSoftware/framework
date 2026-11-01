return {
    client = {
        MONEY_UPDATED = {
            name = 'pocus_framework:client:moneyUpdated',
            payload = { wallet = 'string', money = 'number' },
        },
        WALLET_CHANGED = {
            name = 'pocus_framework:client:walletChanged',
            payload = { wallet = 'string?', money = 'number?' },
        },
        XP_UPDATED = {
            name = 'pocus_framework:client:xpUpdated',
            payload = { xp = 'number', level = 'integer', levelXp = 'number', nextLevelXp = 'number' },
        },
    },

    callbacks = {
        GET_PLAYER_MONEY = {
            name = 'pocus_framework:server:getPlayerMoney',
            args = { { 'wallet', 'string' } },
            returns = 'number?',
        },
    },
}
