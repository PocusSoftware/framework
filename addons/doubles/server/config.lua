return {
    -- Paid through the economy addon. Money only with an `economy` wallet.
    Rewards = {
        doubles = {
            kill = { xp = { min = 10, max = 30 } },
            win = { xp = { min = 100, max = 150 } },
        },
    },

    Doubles = {
        teamSize = 1, -- TEMP: 1v1 for testing with two players, 2 for real doubles
        scoreLimit = 10, -- team kills to win
    },
}
