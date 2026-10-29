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
        trailPoints = 300, -- points kept per trail, about 30 seconds at full speed
        trailPointDistance = 1.5, -- metres between trail points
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
        -- The eight Deadline colours, one per rider in join order. `outfit` is worn over the saved
        -- appearance during the game, build it in `outfitmenu` (F8) and paste its dump here.
        colors = {
            { label = 'Yellow', rgb = { 255, 220, 0 }, outfit = nil },
            { label = 'Green', rgb = { 60, 255, 60 }, outfit = nil },
            { label = 'Orange', rgb = { 255, 120, 0 }, outfit = nil },
            { label = 'Purple', rgb = { 150, 60, 255 }, outfit = nil },
            { label = 'Pink', rgb = { 255, 40, 200 }, outfit = nil },
            { label = 'Red', rgb = { 255, 30, 30 }, outfit = nil },
            { label = 'Blue', rgb = { 30, 110, 255 }, outfit = nil },
            { label = 'White', rgb = { 240, 240, 255 }, outfit = nil },
        },
    },

    Sumo = {
        -- TEMP: the sumo map is not done, cars start in a ring on the usual platform.
        center = vec4(942.6111, -3075.3169, 341.2969, 308.1449),
        startRadius = 12.0, -- metres from the centre to the start ring
        vehicle = 'sultan',
        -- A car below the platform by this much is out. TEMP: sized for the usual platform.
        fallDepth = 4.0, -- metres
        -- When time runs out with more than one car left, a dome around the centre shrinks and
        -- leaving it is out. TEMP: sized for the usual platform.
        suddenDeath = {
            startRadius = 30.0, -- metres
            endRadius = 6.0, -- metres
            shrinkTime = 45, -- seconds
        },
        -- One colour per player in join order, painted on their car.
        colors = {
            { label = 'Yellow', rgb = { 255, 220, 0 } },
            { label = 'Green', rgb = { 60, 255, 60 } },
            { label = 'Orange', rgb = { 255, 120, 0 } },
            { label = 'Purple', rgb = { 150, 60, 255 } },
            { label = 'Pink', rgb = { 255, 40, 200 } },
            { label = 'Red', rgb = { 255, 30, 30 } },
            { label = 'Blue', rgb = { 30, 110, 255 } },
            { label = 'White', rgb = { 240, 240, 255 } },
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
