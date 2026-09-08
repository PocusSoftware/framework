return {

    Rewards = {
        kill = {
            money = { min = 100, max = 500 },
            xp = { min = 10, max = 30 },
        },
    },

    Duel = {
        rounds = 3,
        roundDuration = 2 * 60000,
    },

    Crews = {
        maxMembers = 5,
        fightSize = 5,
        challengeTimeout = 60000, -- ms
    },

    Events = {
        multiplier = 2.0,
        duration = 1200000, -- 20 minutes
    },

    Leaderboard = {
        updateInterval = 30000,
        topCount = 10,
    },

}
