return {
    -- Paid through the economy addon. Money only with an `economy` wallet.
    Rewards = {
        tron = {
            kill = { xp = { min = 15, max = 35 } },
            win = { xp = { min = 150, max = 200 } },
        },
    },

    Tron = {
        lives = 3,
        matchDuration = 300, -- seconds, then the most lives wins or sudden death starts, 0 for endless
        respawnDelay = 2, -- seconds after a crash until the new bike
        tickInterval = 100, -- ms between trail checks
        crashRadius = 0.8, -- metres a bike may come to a trail
        ownTrailGrace = 6, -- newest own trail points that can not be hit
        crashTimeout = 3, -- seconds before a crash that never arrived as a death counts anyway
    },
}
