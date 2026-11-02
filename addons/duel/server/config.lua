return {
    -- Paid through the economy addon. Money only with an `economy` wallet.
    Rewards = {
        duel = {
            kill = { xp = { min = 10, max = 30 } },
            win = { xp = { min = 100, max = 150 } },
        },
    },

    Duel = {
        rounds = 3,
        roundDuration = 120, -- seconds, 0 for endless
    },
}
