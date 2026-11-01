return {
    -- GTA Online adversary and Arena War music under every running game. A game starts with the
    -- song its mode picks with `options.music` (a playlist event), otherwise a random one, F3
    -- switches through the whole playlist. Players turn it off with `music`. Any music event can be tried in game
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
        stopEvent = 'GLOBAL_KILL_MUSIC',
        switchDelay = 300, -- ms between stopping a song and starting the next
    },
}
