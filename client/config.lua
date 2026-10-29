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

    -- GTA Online job scores under every running game. Players turn it off with `music`.
    Music = {
        enabled = true, -- default for players who never toggled it
        tracks = {
            'MP_MC_START_FUNK_JAM_3',
            'MP_MC_START_CITY_8',
            'MP_MC_START_HEIST_8',
            'MP_MC_START_STREETS_OF_FORTUNE_8',
            'MP_MC_START_DR_DESTRUCTO_8',
            'MP_MC_START_TRACK_EIGHT_8',
        },
        stopEvent = 'MP_MC_STOP',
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
