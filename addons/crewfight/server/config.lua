return {
    -- Paid through the economy addon. Money only with an `economy` wallet.
    Rewards = {
        crewfight = {
            kill = { xp = { min = 10, max = 30 } },
            win = { xp = { min = 150, max = 200 } },
        },
    },

    Fight = {
        size = 1, -- TEMP: 1v1 for testing with two players, 5 for real crew fights
        scoreLimit = 20, -- team kills to win a fight
        challengeTimeout = 60, -- seconds
    },
}
