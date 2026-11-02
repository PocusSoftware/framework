return {
    -- Paid through the economy addon. Money only with an `economy` wallet.
    Rewards = {
        sumo = {
            win = { xp = { min = 150, max = 200 } },
        },
    },

    Sumo = {
        rounds = 3, -- best of, the first to win most of them takes the match
        roundDuration = 180, -- seconds, then sudden death if more than one car is left, 0 for endless
        roundEndDelay = 4, -- seconds between a round's result and the next round
        overtime = 15, -- seconds after the dome fully shrank until the round is a draw
        tickInterval = 100, -- ms between fall checks
    },
}
