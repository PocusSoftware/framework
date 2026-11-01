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

    -- GTA Online adversary and Arena War music under every running game. A game starts with the
    -- song of its stats group in `modeSongs`, otherwise a random one, F3 switches through the
    -- whole playlist. Players turn it off with `music`. Any music event can be tried in game
    -- with `musictest <event>`, the names are in DurtyFree's musicEventNames.json.
    Music = {
        enabled = true, -- default for players who never toggled it
        playlist = {
            { event = 'AW_LOBBY_MUSIC_START', label = 'Arena War' },
            { event = 'BKR_DEADLINE_START_MUSIC', label = 'Deadline' },
            { event = 'PENNED_IN_START_MUSIC', label = 'Penned In' },
            { event = 'CAGED_IN_START_MUSIC', label = 'Caged In' },
            { event = 'KILL_LIST_START_MUSIC', label = 'Kill List' },
            { event = 'MP_DM_START_ALL', label = 'Deathmatch' },
            { event = 'MP_LTS', label = 'Last Team Standing' },
            { event = 'MP_MC_CASINO_BRAWL_START', label = 'Casino Brawl' },
            { event = 'SMG_MP_INFERNO_START_MUSIC', label = 'Inferno' },
            { event = 'MP_MC_TUNER_START_MUSIC', label = 'Tuners' },
            { event = 'MP_MC_FIXER_START_MUSIC', label = 'The Contract' },
            { event = 'LOWRIDER_START_MUSIC', label = 'Lowriders' },
            { event = 'SALVAGE_START_MUSIC', label = 'Salvage' },
        },
        -- Stats group -> index into `playlist`.
        modeSongs = {
            rocketleague = 1,
            tron = 2,
            sumo = 3,
            prophunt = 5,
            ffa = 6,
        },
        stopEvent = 'GLOBAL_KILL_MUSIC',
        switchDelay = 300, -- ms between stopping a song and starting the next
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
        hiddenIn = { prophunt = true }, -- modes where ids would give players away
    },

}
