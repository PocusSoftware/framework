return {

    ActioncooldownTime = 5000,
    ActionProgressDuration = 2000,

    ClothingMenu = {
        coords = vec4(963.8196, -3076.0552, 340.2901, 180.0),
    },

    Safezone = {
        checkpointType = 45,
        color = { r = 139, g = 69, b = 119, a = 180 },
    },

    -- GTA Online adversary and Arena War music under every running game, a random track of the
    -- game's stats group or `default`. Players turn it off with `music`. Any music event can be
    -- tried in game with `musictest <event>`, the names are in DurtyFree's musicEventNames.json.
    Music = {
        enabled = true, -- default for players who never toggled it
        tracks = {
            rocketleague = { 'AW_LOBBY_MUSIC_START' },
            tron = { 'BKR_DEADLINE_START_MUSIC' },
            sumo = { 'PENNED_IN_START_MUSIC', 'CAGED_IN_START_MUSIC' },
            ffa = { 'MP_DM_START_ALL', 'KILL_LIST_START_MUSIC' },
            default = { 'MP_LTS', 'MP_MC_TUNER_START_MUSIC', 'MP_MC_FIXER_START_MUSIC' },
        },
        stopEvent = 'GLOBAL_KILL_MUSIC',
    },

    Spawn = {
        deathRespawnDelay = 3000,
        loadTimeout = 5000,
        fadeDuration = 400,
        countdownStep = 1000,
        model = `mp_m_freemode_01`,
    },

    Damage = {
        displayDuration = 1000,
        textScale = 0.35,
        textFont = 4,
        hitColors = {
            armor = { r = 133, g = 5, b = 237, a = 255 },
            health = { r = 222, g = 37, b = 232, a = 255 },
        },
    },

    IdOverhead = {
        maxTagDistance = 20.0,
    },

}
