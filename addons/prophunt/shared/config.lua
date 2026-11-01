return {
    Prophunt = {
        -- TEMP: no map yet, Legion Square has benches, bins and planters to hide between.
        center = vec3(195.0, -935.0, 30.7),
        radius = 60.0, -- metres, props outside of it are shown to the hunters
        hunterSpawn = vec4(161.6, -989.2, 30.1, 340.0),
        propSpawn = vec4(195.0, -935.0, 30.7, 160.0),
        hunterLoadout = { 'WEAPON_SMG', 'WEAPON_PISTOL' },
        propHealth = 150, -- max health of every disguise, a ped is dead below 100
        missDamage = 5, -- health a hunter loses for a shot that hits no prop
        pickDistance = 4.0, -- metres a prop may be from the object it copies
        -- Disguises a prop can turn into, by looking at a world object of the same model or
        -- going through the list. Every client creates them itself, F8 prints the ones that do
        -- not exist.
        models = {
            -- Street
            'prop_bin_01a',
            'prop_bin_05a',
            'prop_bin_07a',
            'prop_dumpster_01a',
            'prop_rub_binbag_01',
            'prop_rub_binbag_03',
            'prop_bench_01a',
            'prop_bench_05',
            'prop_fire_hydrant_1',
            'prop_postbox_01a',
            'prop_news_disp_02a',
            'prop_news_disp_03a',
            'prop_elecbox_02a',
            'prop_parknmeter_01',
            'prop_phonebox_04',
            'prop_atm_01',
            'prop_vend_soda_01',
            'prop_vend_coffe_01',
            'prop_roadcone02a',
            'prop_mp_cone_01',
            'prop_barrier_work05',
            -- Boxes and barrels
            'prop_barrel_01a',
            'prop_barrel_02a',
            'prop_cs_cardbox_01',
            'prop_box_wood02a',
            'prop_tool_box_04',
            'prop_rub_tyre_01',
            -- Plants and furniture
            'prop_plant_int_01a',
            'prop_pot_plant_01a',
            'prop_chair_01a',
            'prop_table_03',
            'prop_watercooler',
        },
        variations = 8, -- texture variations a prop can go through, models without them ignore it
        -- GTA sounds a prop can taunt with, played at the prop for everyone in range. A prop picks
        -- one, the automatic taunt plays the last picked. `set` is the soundset, nil plays the sound
        -- by its own name. `bank` is a script audio bank the sound needs loaded first. `duration` stops
        -- the sound after that many ms, for sounds that loop like held horns.
        taunts = {
            { label = 'Tug Horn', name = 'dlc_apt_resident_vehicles_tug_horn', duration = 1500 }, -- TEMP: check in game it plays without a soundset and how long
            { label = 'Crash', name = 'Crash', set = 'DLC_Biker_DL_Sounds' }, -- TEMP: check in game it plays positional
            { label = 'Knock Out', name = 'Vehicle_Destroyed', set = 'DLC_LOW2_Sumo_Soundset' }, -- TEMP: check in game it plays positional
            { label = 'Goal', name = 'Score_Goal', set = 'DLC_AW_BB_Sounds' }, -- TEMP: check in game it plays positional
            { label = 'Pop', name = 'Bomb_Ball_Explode', set = 'DLC_AW_BB_Sounds' }, -- TEMP: check in game it plays positional
            { label = 'Loser', name = 'LOSER', set = 'CELEBRATION_SOUNDSET' }, -- TEMP: check in game it plays positional
        },
        -- Played for everyone at a prop that got hit by a hunter.
        hitEffects = {
            { asset = 'scr_rcbarry2', name = 'scr_clown_appears', scale = 1.5 }, -- clown poof
            { asset = 'scr_xs_celebration', name = 'scr_xs_confetti_burst', scale = 1.5 },
        },
        hitSound = { name = 'CHECKPOINT_PERFECT', set = 'HUD_MINI_GAME_SOUNDSET' }, -- the hunter hears it
        tauntRange = 60.0, -- metres the taunt carries
        teams = {
            hunters = { hudColour = 6 }, -- labels in locales/en.json, prophunt.teams
            props = { hudColour = 9 },
        },
    },
}
