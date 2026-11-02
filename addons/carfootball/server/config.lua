return {
    -- Paid through the economy addon. Money only with an `economy` wallet.
    Rewards = {
        carfootball = {
            win = { xp = { min = 150, max = 200 } },
        },
    },

    CarFootball = {
        teamSize = 1, -- TEMP: 1v1 for testing with two players, up to 4 per team
        soloTest = true, -- TEMP: a match starts with a single player, for testing alone
        matchDuration = 300, -- seconds of play, the clock stops between a goal and the kickoff, 0 for endless
        goalDelay = 4, -- seconds after a goal until the kickoff
        kickoffDelay = 4, -- seconds after the kickoff spawn until the ball drops
        respawnDelay = 2, -- seconds after a car fell off or its driver died
        ballCreateTimeout = 3, -- seconds to wait for the ball entity to exist
        tickInterval = 100, -- ms between goal checks
    },
}
