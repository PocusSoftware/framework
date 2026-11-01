return {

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

}
