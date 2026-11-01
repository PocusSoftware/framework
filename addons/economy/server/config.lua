return {
    -- Wallets a mode can use through `economy`. Balances start at startingMoney.
    Economies = {
        ffa = { startingMoney = 2000 },
    },

    -- Wallet /givemoney pays into when none is given.
    DefaultWallet = 'ffa',

    Events = {
        multiplier = 2.0,
        duration = 20, -- minutes
    },

    Leaderboard = {
        updateInterval = 30, -- seconds
        topCount = 10,
    },
}
