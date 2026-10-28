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
        },
        crewfight = {
            kill = { xp = { min = 10, max = 30 } },
        },
    },

    -- Wallets a mode can use through `economy`. Balances start at startingMoney.
    Economies = {
        ffa = { startingMoney = 2000 },
    },

    -- Wallet shown and spent from outside of a game (weapon shop, attachments).
    LobbyEconomy = 'ffa',

    -- XP to go from level n to n + 1 is baseXp + (n - 1) * stepXp.
    Progression = {
        baseXp = 1000,
        stepXp = 250,
    },

    Gamemodes = {
        lobbyCountdown = 30, -- seconds, for modes with `lobby`
    },

    Duel = {
        rounds = 3,
        roundDuration = 120, -- seconds
    },

    Crews = {
        maxMembers = 5,
        fightSize = 5,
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
