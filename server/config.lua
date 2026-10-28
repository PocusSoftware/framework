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
        crewfight = {
            kill = { xp = { min = 10, max = 30 } },
            win = { xp = { min = 150, max = 200 } },
        },
    },

    -- Wallets a mode can use through `economy`. Balances start at startingMoney.
    Economies = {
        ffa = { startingMoney = 2000 },
    },

    -- Wallet shown and spent from outside of a game (weapon shop, attachments).
    LobbyEconomy = 'ffa',

    Gamemodes = {
        lobbyCountdown = 30, -- seconds, for modes with `lobby`
    },

    -- Set teamSize to 1 to play it 1v1.
    Doubles = {
        teamSize = 2,
        scoreLimit = 10, -- team kills to win
    },

    Duel = {
        rounds = 3,
        roundDuration = 120, -- seconds
    },

    Crews = {
        maxMembers = 5,
        fightSize = 5, -- members per crew in a fight, 1 plays it 1v1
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
