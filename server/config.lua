return {

    -- Per mode. Money is only paid in modes with an economy.
    Rewards = {
        ffa = {
            kill = { money = { min = 100, max = 500 }, xp = { min = 10, max = 30 } },
        },
        duel = {
            kill = { xp = { min = 10, max = 30 } },
            win = { xp = { min = 100, max = 150 } },
        },
        gungame = {
            kill = { xp = { min = 10, max = 30 } },
            win = { xp = { min = 150, max = 200 } },
        },
        doubles = {
            kill = { xp = { min = 10, max = 30 } },
            win = { xp = { min = 100, max = 150 } },
        },
        tron = {
            kill = { xp = { min = 15, max = 35 } },
            win = { xp = { min = 150, max = 200 } },
        },
        crewfight = {
            kill = { xp = { min = 10, max = 30 } },
            win = { xp = { min = 150, max = 200 } },
        },
        sumo = {
            win = { xp = { min = 150, max = 200 } },
        },
        rocketleague = {
            win = { xp = { min = 150, max = 200 } },
        },
        prophunt = {
            kill = { xp = { min = 15, max = 35 } },
            win = { xp = { min = 150, max = 200 } },
        },
    },

    -- Wallets a mode can use through `economy`. Balances start at startingMoney.
    Economies = {
        ffa = { startingMoney = 2000 },
    },

    -- Wallet of the weapon shop and attachments, only usable inside the modes that use it.
    ShopEconomy = 'ffa',

    -- Medkit and armour hotkeys, only usable in the groups listed.
    QuickActions = {
        groups = { ffa = true },
        cooldown = 5, -- seconds per action
        armour = 100,
    },

    -- Headshot Only: shooters deal no damage of their own, a headshot deals this instead.
    HeadshotOnly = {
        damage = 200, -- a full health ped dies to one
    },

    Gamemodes = {
        lobbyCountdown = 30, -- seconds, for modes with `lobby`
        resultDuration = 8, -- seconds the end screen plays before players leave the game
    },

    Doubles = {
        teamSize = 1, -- TEMP: 1v1 for testing with two players, 2 for real doubles
        scoreLimit = 10, -- team kills to win
    },

    Tron = {
        lives = 3,
        matchDuration = 300, -- seconds, then the most lives wins or sudden death starts
        respawnDelay = 2, -- seconds after a crash until the new bike
        tickInterval = 100, -- ms between trail checks
        crashRadius = 0.8, -- metres a bike may come to a trail
        ownTrailGrace = 6, -- newest own trail points that can not be hit
        crashTimeout = 3, -- seconds before a crash that never arrived as a death counts anyway
    },

    Sumo = {
        rounds = 3, -- best of, the first to win most of them takes the match
        roundDuration = 180, -- seconds, then sudden death if more than one car is left
        roundEndDelay = 4, -- seconds between a round's result and the next round
        overtime = 15, -- seconds after the dome fully shrank until the round is a draw
        tickInterval = 100, -- ms between fall checks
    },

    Prophunt = {
        rounds = 4, -- even, so everyone hunts and hides as often
        hideTime = 30, -- seconds the hunters wait blind while the props hide
        seekTime = 180, -- seconds the hunters have to find every prop
        roundEndDelay = 4, -- seconds between the last prop found and the next round
        respawnDelay = 2, -- seconds until a hunter who shot themselves, or a found prop, is back
        hitDamage = 10, -- health a hit on a disguise takes, a prop has about 50
        shotRange = 120.0, -- metres a hunter may be from the prop they hit
        shotInterval = 60, -- ms between two hits of one hunter, faster than any loadout weapon fires
        tauntCooldown = 3, -- seconds between two taunts of one prop
        autoTauntInterval = 25, -- seconds a hidden prop is quiet until it taunts on its own
    },

    RocketLeague = {
        teamSize = 1, -- TEMP: 1v1 for testing with two players, up to 4 per team
        soloTest = true, -- TEMP: a match starts with a single player, for testing alone
        matchDuration = 300, -- seconds of play, the clock stops between a goal and the kickoff
        goalDelay = 4, -- seconds after a goal until the kickoff
        kickoffDelay = 4, -- seconds after the kickoff spawn until the ball drops
        respawnDelay = 2, -- seconds after a car fell off or its driver died
        ballCreateTimeout = 3, -- seconds to wait for the ball entity to exist
        tickInterval = 100, -- ms between goal checks
    },

    Duel = {
        rounds = 3,
        roundDuration = 120, -- seconds
    },

    Crews = {
        maxMembers = 5,
        fightSize = 1, -- TEMP: 1v1 for testing with two players, 5 for real crew fights
        fightScoreLimit = 20, -- team kills to win a fight
        challengeTimeout = 60, -- seconds
    },

    Events = {
        multiplier = 2.0,
        duration = 20, -- minutes
    },

    Leaderboard = {
        updateInterval = 30, -- seconds
        topCount = 10,
    },

}
