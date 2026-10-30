return {

    -- XP to go from level n to n + 1 is baseXp + (n - 1) * stepXp.
    Progression = {
        baseXp = 1000,
        stepXp = 250,
    },

    Voice = {
        localDistance = 15.0,
    },

    Safezone = {
        coords = vec4(942.6111, -3075.3169, 341.2969, 308.1449),
        scale = 5.0,
    },

    FFA = {
        coords = vec4(942.6111, -3075.3169, 341.2969, 308.1449),
    },

    GunGame = {
        coords = vec4(942.6111, -3075.3169, 341.2969, 308.1449),
        weapons = {
            { hash = 'weapon_pistol', label = 'Pistol' },
            { hash = 'weapon_combatpistol', label = 'Combat Pistol' },
            { hash = 'weapon_appistol', label = 'AP Pistol' },
            { hash = 'weapon_smg', label = 'SMG' },
            { hash = 'weapon_assaultrifle', label = 'Assault Rifle' },
            { hash = 'weapon_carbinerifle', label = 'Carbine Rifle' },
            { hash = 'weapon_advancedrifle', label = 'Advanced Rifle' },
            { hash = 'weapon_sniperrifle', label = 'Sniper Rifle' },
            { hash = 'weapon_knife', label = 'Knife' },
        },
    },

    Tron = {
        -- TEMP: the tron map is not done, riders start in a row on the usual platform.
        center = vec4(942.6111, -3075.3169, 341.2969, 308.1449),
        spacing = 4.0, -- metres between bikes at the start
        bike = 'shotaro',
        trailHeight = 1.2, -- metres
        -- Like Deadline the trail is a tail of limited length that follows the bike, its end
        -- fading out. A crashed rider's trail fades away and stops being deadly at once.
        trailPoints = 40, -- points kept per trail, 60 metres with `trailPointDistance`
        trailFadePoints = 12, -- oldest points of a trail that fade out towards its end
        trailVanishTime = 1.0, -- seconds a crashed rider's trail takes to fade away
        trailPointDistance = 1.5, -- metres between trail points
        trailOffset = 1.0, -- metres behind the rider the trail comes out, the back of the bike
        minSpeed = 12.0, -- m/s, bikes never slow down below this while the match runs
        respawnGrace = 3, -- seconds a respawned rider is invincible and passes through trails
        -- When time runs out with a tie, the leaders ride on in a dome around the centre that
        -- shrinks, leaving it is out. TEMP: sized for the usual platform.
        suddenDeath = {
            startRadius = 40.0, -- metres
            endRadius = 8.0, -- metres
            shrinkTime = 60, -- seconds
        },
        -- Picked up by riding through them. TEMP: spawnRadius is sized for the usual platform.
        powerups = {
            kinds = { 'boost', 'zoned', 'hop' },
            interval = 10, -- seconds between new power-ups
            max = 3, -- on the arena at once
            spawnRadius = 25.0, -- metres around the centre
            pickupRadius = 3.0, -- metres
            boostSpeed = 15.0, -- m/s added by boost
            zonedDuration = 5, -- seconds of slow motion for the rider
            zonedTimeScale = 0.5,
            hopVelocity = 8.0, -- m/s upwards, enough to clear a trail
        },
        -- The Deadline suit, worn over the saved appearance during the game. The suit, pants, shoes
        -- and helmet come in textures 0 to 10, each colour below picks its own.
        outfit = {
            components = {
                [3] = { collection = 'Male_freemode_mpLTS', drawable = 0, texture = 0 },
                [4] = { collection = 'mp_m_bikerdlc_01', drawable = 6, texture = 0 },
                [5] = { collection = '', drawable = 0, texture = 0 },
                [6] = { collection = 'mp_m_bikerdlc_01', drawable = 5, texture = 0 },
                [7] = { collection = '', drawable = 0, texture = 0 },
                [8] = { collection = '', drawable = 15, texture = 0 },
                [9] = { collection = '', drawable = 0, texture = 0 },
                [10] = { collection = '', drawable = 0, texture = 0 },
                [11] = { collection = 'mp_m_bikerdlc_01', drawable = 21, texture = 0 },
            },
            props = {
                [0] = { collection = 'mp_m_bikerdlc_01', drawable = 8, texture = 0 },
                [1] = { collection = '', drawable = -1, texture = 0 },
                [2] = { collection = '', drawable = -1, texture = 0 },
                [6] = { collection = '', drawable = -1, texture = 0 },
                [7] = { collection = '', drawable = -1, texture = 0 },
            },
        },
        -- The slots whose texture follows the rider's colour.
        outfitColored = { components = { 4, 6, 11 }, props = { 0 } },
        -- The eight Deadline colours, one per rider in join order. `hudColour` is the matching HUD
        -- colour id for the scoreboard card, `texture` the suit texture for that colour.
        -- TEMP: textures are guessed, check them in `outfitmenu` (Top colour row) and fix here.
        colors = {
            { label = 'Yellow', rgb = { 255, 220, 0 }, hudColour = 12, texture = 0 },
            { label = 'Green', rgb = { 60, 255, 60 }, hudColour = 18, texture = 1 },
            { label = 'Orange', rgb = { 255, 120, 0 }, hudColour = 15, texture = 2 },
            { label = 'Purple', rgb = { 150, 60, 255 }, hudColour = 21, texture = 3 },
            { label = 'Pink', rgb = { 255, 40, 200 }, hudColour = 24, texture = 4 },
            { label = 'Red', rgb = { 255, 30, 30 }, hudColour = 6, texture = 5 },
            { label = 'Blue', rgb = { 30, 110, 255 }, hudColour = 9, texture = 6 },
            { label = 'White', rgb = { 240, 240, 255 }, hudColour = 1, texture = 7 },
        },
    },

    Sumo = {
        -- Its own arena high above the sea, cars spawn at this height and start in a ring.
        center = vec4(-2200.0, -1600.0, 250.0, 0.0),
        startRadius = 12.0, -- metres from the centre to the start ring
        vehicle = 'sultan',
        -- A round floor of stunt blocks, every client builds it for itself. The blocks are
        -- measured in game, so any model tiles without gaps. Check in game, `IsModelInCdimage`
        -- tells in F8 when the model does not exist.
        arena = {
            model = 'stt_prop_stunt_bblock_huge_01',
            radius = 25.0, -- metres, blocks with their middle inside this make the floor
            floorDepth = 1.0, -- metres the floor's top lies below `center`
            tints = { 0, 1 }, -- texture variations, alternated like a chessboard
        },
        -- A car below `center` by this much is out.
        fallDepth = 4.0, -- metres
        -- When time runs out with more than one car left, a dome around the centre shrinks and
        -- leaving it is out.
        suddenDeath = {
            startRadius = 25.0, -- metres
            endRadius = 6.0, -- metres
            shrinkTime = 45, -- seconds
        },
        -- One colour per player in join order, painted on their car.
        colors = {
            { label = 'Yellow', rgb = { 255, 220, 0 }, hudColour = 12 },
            { label = 'Green', rgb = { 60, 255, 60 }, hudColour = 18 },
            { label = 'Orange', rgb = { 255, 120, 0 }, hudColour = 15 },
            { label = 'Purple', rgb = { 150, 60, 255 }, hudColour = 21 },
            { label = 'Pink', rgb = { 255, 40, 200 }, hudColour = 24 },
            { label = 'Red', rgb = { 255, 30, 30 }, hudColour = 6 },
            { label = 'Blue', rgb = { 30, 110, 255 }, hudColour = 9 },
            { label = 'White', rgb = { 240, 240, 255 }, hudColour = 1 },
        },
    },

    RocketLeague = {
        -- The arena over the sea west of the airport, streamed from `stream_enhanced/<ipl>.ymap`
        -- and built in Blender by `tools/rocketleague_arena`. The field below matches its walls
        -- and goals, move both together. Its length runs along the heading, team a defends the
        -- goal behind the centre.
        ipl = 'pocus_rocketleague',
        center = vec4(-3000.0, -3000.0, 300.0, 0.0),
        fieldLength = 84.0, -- metres, goal line to goal line
        fieldWidth = 64.0, -- metres, the ball also bounces off invisible side and end walls
        -- The goal posts stand 18 m apart and 9 m high, a ball counts a little inside them.
        goalWidth = 17.0, -- metres
        goalDepth = 5.5, -- metres behind the goal line
        goalHeight = 8.5, -- metres
        fallDepth = 4.0, -- metres below the field a car or the ball counts as fallen off
        kickoffDistance = 15.0, -- metres from the centre to a team's kickoff row
        spacing = 5.0, -- metres between cars of a team at kickoff
        -- Picked in the lobby for the whole game, the first is the default. Every car boosts the
        -- same way, `handling` overrides CHandlingData fields of that car, see SET_VEHICLE_HANDLING_FLOAT.
        vehicles = {
            { model = 'sultan', label = 'Sultan' },
            {
                model = 'voltic2',
                label = 'Rocket Voltic',
                -- TEMP: guessed to make it drive like the Sultan, tune after testing.
                handling = {
                    fInitialDriveForce = 0.36,
                    fInitialDriveMaxFlatVel = 165.0,
                    fDriveInertia = 1.0,
                    fTractionCurveMax = 2.6,
                    fTractionCurveMin = 2.4,
                    fSteeringLock = 40.0,
                    fLowSpeedTractionLossMult = 0.6,
                },
            },
        },
        -- Mod types maxed out on every car, see SET_VEHICLE_MOD: engine, brakes, transmission,
        -- suspension, then spoiler, bumpers, skirts, exhaust, grille, hood and roof.
        tuning = { 11, 12, 13, 15, 0, 1, 2, 3, 4, 6, 7, 10 },
        -- Check in game, `IsModelInCdimage` tells in F8 when the model does not exist.
        ball = 'stt_prop_stunt_soccer_ball',
        ballMass = nil, -- kg, nil keeps the model's own physics
        jumpVelocity = 7.0, -- m/s upwards
        doubleJumpWindow = 1.5, -- seconds after a jump the second one can follow
        jumpGrace = 0.2, -- seconds after a jump the still compressed wheels do not count as on the ground
        dodgeVelocity = 9.0, -- m/s a second jump with a direction held pushes the car that way
        flipSpeed = 7.0, -- radians per second the car spins at the start of a dodge
        flipDamping = 3.0, -- per second, how fast the flip's spin slows down in the air
        flipCancel = 3.0, -- per second at a full stick against the flip, added to `flipDamping`
        grip = 8.0, -- how fast sideways sliding dies off on the ground, higher grips harder
        -- W, S, A and D spin the car in the air, a dodge's spin can be steered across its
        -- direction. A tilted car on some of its wheels rolls with A and D too, weaker.
        airRoll = {
            acceleration = 6.0, -- radians per second, per second
            maxSpeed = 3.5, -- radians per second, the roll never adds speed beyond this
            damping = 2.0, -- per second, how fast a spin dies down once no direction is held
            groundTilt = 0.95, -- the car's up vector pointing less up than this counts as tilted
            groundFactor = 0.4, -- share of `acceleration` and `maxSpeed` a roll on some wheels gets
        },
        -- A jump while on the roof or side flips the car back onto its wheels. One on only some
        -- wheels is a smaller hop that turns the car level, no double jump follows it.
        upright = {
            threshold = 0.3, -- the car's up vector pointing less up than this counts as capsized
            groundHeight = 1.5, -- metres, only counts as capsized this close to the ground
            lift = 4.0, -- m/s upwards
            spin = 5.0, -- radians per second the car rolls back over
            correctLift = 3.0, -- m/s upwards of the hop on some wheels
            correctSpin = 6.0, -- radians per second the hop turns the car at a 90 degree tilt
            correctTime = 0.8, -- seconds at most the hop keeps turning the car
            level = 0.98, -- the car's up vector pointing more up than this counts as level
        },
        -- Drift while shift is held, turning in harder with the steering.
        superslide = {
            turnRate = 2.6, -- radians per second the car turns in while steering, at `fullSpeed`
            minSpeed = 2.0, -- m/s, slower cars do not slide-turn, no spinning on the spot
            fullSpeed = 12.0, -- m/s, the turn grows with the speed up to this
            grip = 1.0, -- sideways grip while shift is held, much lower so the car drifts
        },
        boost = {
            max = 100,
            drain = 50, -- per second while boosting
            regen = 10, -- per second
            cooldown = 3, -- seconds an empty boost can not be used or refill
            acceleration = 20.0, -- m/s per second
            maxSpeed = 40.0, -- m/s, boost stops adding speed above this
        },
        teams = {
            a = { label = 'Blue', rgb = { 30, 110, 255 }, hudColour = 9 },
            b = { label = 'Orange', rgb = { 255, 120, 0 }, hudColour = 15 },
        },
    },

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
        -- Played at a prop that taunts (E), one at random. TEMP: check in game, a silent one
        -- does not exist, the names are in DurtyFree's soundNames list.
        taunts = {
            { name = 'Horn', set = 'DLC_Apt_Yacht_Ambient_Soundset' },
            { name = 'CONFIRM_BEEP', set = 'HUD_MINI_GAME_SOUNDSET' },
            { name = 'Beep_Red', set = 'DLC_HEIST_HACKING_SNAKE_SOUNDS' },
            { name = 'Beep_Green', set = 'DLC_HEIST_HACKING_SNAKE_SOUNDS' },
            { name = 'TIMER_STOP', set = 'HUD_MINI_GAME_SOUNDSET' },
        },
        tauntRange = 60.0, -- metres the taunt carries
        teams = {
            hunters = { label = 'Hunters', hudColour = 6 },
            props = { label = 'Props', hudColour = 9 },
        },
    },

    Arenas = {
        crewfight = {
            teamA = { vec4(942.6111, -3075.3169, 341.2969, 308.1449) },
            teamB = { vec4(942.6111, -3075.3169, 341.2969, 308.1449) },
        },
        doubles = {
            teamA = { vec4(942.6111, -3075.3169, 341.2969, 308.1449) },
            teamB = { vec4(942.6111, -3075.3169, 341.2969, 308.1449) },
        },
        duel = {
            vec4(942.6111, -3075.3169, 341.2969, 308.1449),
            vec4(942.6111, -3075.3169, 341.2969, 308.1449),
        },
    },

    WeaponShop = {
        weapons = {
            {
                name = 'AP Pistol',
                hash = 'weapon_appistol',
                price = 0,
                label = 'AP Pistol',
            },
            {
                name = 'Combat Pistol',
                hash = 'weapon_combatpistol',
                price = 750,
                label = 'Combat Pistol',
            },
            {
                name = 'SMG',
                hash = 'weapon_smg',
                price = 1500,
                label = 'SMG',
            },
            {
                name = 'Assault Rifle',
                hash = 'weapon_assaultrifle',
                price = 2500,
                label = 'Assault Rifle',
            },
            {
                name = 'Carbine Rifle',
                hash = 'weapon_carbinerifle',
                price = 3000,
                label = 'Carbine Rifle',
            },
            {
                name = 'Advanced Rifle',
                hash = 'weapon_advancedrifle',
                price = 3500,
                label = 'Advanced Rifle',
            },
            {
                name = 'Sniper Rifle',
                hash = 'weapon_sniperrifle',
                price = 5000,
                label = 'Sniper Rifle',
            },
        },
    },

    WeaponAttachments = {
        ['weapon_carbinerifle'] = {
            ['flashlight'] = {
                {
                    label = 'Tactical Flashlight',
                    hash = `COMPONENT_AT_AR_FLSH`,
                    price = 300,
                },
            },
            ['suppressor'] = {
                {
                    label = 'Tactical Suppressor',
                    hash = `COMPONENT_AT_AR_SUPP`,
                    price = 500,
                },
            },
            ['scope'] = {
                { label = 'Scope', hash = `COMPONENT_AT_SCOPE_MEDIUM`, price = 750 },
            },
            ['grip'] = {
                { label = 'Grip', hash = `COMPONENT_AT_AR_AFGRIP`, price = 300 },
            },
            ['magazine'] = {
                {
                    label = 'Extended Magazine',
                    hash = `COMPONENT_CARBINERIFLE_CLIP_02`,
                    price = 400,
                },
                {
                    label = 'Drum Magazine',
                    hash = `COMPONENT_CARBINERIFLE_CLIP_03`,
                    price = 600,
                },
            },
        },
        ['weapon_assaultrifle'] = {
            ['flashlight'] = {
                {
                    label = 'Tactical Flashlight',
                    hash = `COMPONENT_AT_AR_FLSH`,
                    price = 300,
                },
            },
            ['suppressor'] = {
                {
                    label = 'Tactical Suppressor',
                    hash = `COMPONENT_AT_AR_SUPP_02`,
                    price = 500,
                },
            },
            ['scope'] = {
                { label = 'Scope', hash = `COMPONENT_AT_SCOPE_MACRO`, price = 750 },
            },
            ['grip'] = {
                { label = 'Grip', hash = `COMPONENT_AT_AR_AFGRIP`, price = 300 },
            },
            ['magazine'] = {
                {
                    label = 'Extended Magazine',
                    hash = `COMPONENT_ASSAULTRIFLE_CLIP_02`,
                    price = 400,
                },
                {
                    label = 'Drum Magazine',
                    hash = `COMPONENT_ASSAULTRIFLE_CLIP_03`,
                    price = 800,
                },
            },
        },
        ['weapon_smg'] = {
            ['flashlight'] = {
                {
                    label = 'Tactical Flashlight',
                    hash = `COMPONENT_AT_AR_FLSH`,
                    price = 300,
                },
            },
            ['suppressor'] = {
                { label = 'Suppressor', hash = `COMPONENT_AT_PI_SUPP`, price = 400 },
            },
            ['scope'] = {
                {
                    label = 'Scope',
                    hash = `COMPONENT_AT_SCOPE_MACRO_02`,
                    price = 600,
                },
            },
            ['magazine'] = {
                {
                    label = 'Extended Magazine',
                    hash = `COMPONENT_SMG_CLIP_02`,
                    price = 300,
                },
                {
                    label = 'Drum Magazine',
                    hash = `COMPONENT_SMG_CLIP_03`,
                    price = 500,
                },
            },
        },
        ['weapon_combatpistol'] = {
            ['flashlight'] = {
                {
                    label = 'Tactical Flashlight',
                    hash = `COMPONENT_AT_PI_FLSH`,
                    price = 200,
                },
            },
            ['suppressor'] = {
                { label = 'Suppressor', hash = `COMPONENT_AT_PI_SUPP`, price = 300 },
            },
            ['magazine'] = {
                {
                    label = 'Extended Magazine',
                    hash = `COMPONENT_COMBATPISTOL_CLIP_02`,
                    price = 250,
                },
            },
        },
        ['weapon_appistol'] = {
            ['flashlight'] = {
                {
                    label = 'Tactical Flashlight',
                    hash = `COMPONENT_AT_PI_FLSH`,
                    price = 200,
                },
            },
            ['suppressor'] = {
                { label = 'Suppressor', hash = `COMPONENT_AT_PI_SUPP`, price = 300 },
            },
            ['magazine'] = {
                {
                    label = 'Extended Magazine',
                    hash = `COMPONENT_APPISTOL_CLIP_02`,
                    price = 250,
                },
            },
        },
        ['weapon_pistol'] = {
            ['flashlight'] = {
                {
                    label = 'Tactical Flashlight',
                    hash = `COMPONENT_AT_PI_FLSH`,
                    price = 200,
                },
            },
            ['suppressor'] = {
                { label = 'Suppressor', hash = `COMPONENT_AT_PI_SUPP_02`, price = 300 },
            },
            ['magazine'] = {
                {
                    label = 'Extended Magazine',
                    hash = `COMPONENT_PISTOL_CLIP_02`,
                    price = 250,
                },
            },
        },
        ['weapon_sniperrifle'] = {
            ['suppressor'] = {
                {
                    label = 'Tactical Suppressor',
                    hash = `COMPONENT_AT_AR_SUPP_02`,
                    price = 600,
                },
            },
            ['scope'] = {
                {
                    label = 'Advanced Scope',
                    hash = `COMPONENT_AT_SCOPE_MAX`,
                    price = 1500,
                },
            },
        },
    },

}
