Config = {}

Config.WeaponWheelColor = { r = 200, g = 180, b = 60, a = 255 }
Config.ActioncooldownTime = 5000
Config.ActionProgressDuration = 2000

Config.Rewards = {
    kill = {
        money = { min = 100, max = 500 },
        xp = { min = 10, max = 30 },
    },
}

Config.WeaponShop = {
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
}

Config.WeaponAttachments = {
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
            {
                label = 'Advanced Scope',
                hash = `COMPONENT_AT_SCOPE_MAX`,
                price = 1500,
            },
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
        ['muzzle'] = {
            {
                label = 'Flat Muzzle',
                hash = `COMPONENT_AT_MUZZLE_01`,
                price = 200,
            },
            {
                label = 'Tactical Muzzle',
                hash = `COMPONENT_AT_MUZZLE_02`,
                price = 250,
            },
            { label = 'Fat Muzzle', hash = `COMPONENT_AT_MUZZLE_03`, price = 300 },
            {
                label = 'Precision Muzzle',
                hash = `COMPONENT_AT_MUZZLE_04`,
                price = 350,
            },
            {
                label = 'Heavy Muzzle',
                hash = `COMPONENT_AT_MUZZLE_05`,
                price = 400,
            },
        },
        ['barrel'] = {
            {
                label = 'Heavy Barrel',
                hash = `COMPONENT_AT_CR_BARREL_02`,
                price = 500,
            },
        },
        ['compensator'] = {
            { label = 'Compensator', hash = `COMPONENT_AT_AR_COMP`, price = 400 },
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
                hash = `COMPONENT_AT_AR_SUPP`,
                price = 500,
            },
        },
        ['scope'] = {
            { label = 'Scope', hash = `COMPONENT_AT_SCOPE_MACRO`, price = 750 },
            {
                label = 'Advanced Scope',
                hash = `COMPONENT_AT_SCOPE_MAX`,
                price = 1500,
            },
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
        ['muzzle'] = {
            {
                label = 'Flat Muzzle',
                hash = `COMPONENT_AT_MUZZLE_01`,
                price = 200,
            },
            {
                label = 'Tactical Muzzle',
                hash = `COMPONENT_AT_MUZZLE_02`,
                price = 250,
            },
            { label = 'Fat Muzzle', hash = `COMPONENT_AT_MUZZLE_03`, price = 300 },
            {
                label = 'Precision Muzzle',
                hash = `COMPONENT_AT_MUZZLE_04`,
                price = 350,
            },
            {
                label = 'Heavy Muzzle',
                hash = `COMPONENT_AT_MUZZLE_05`,
                price = 400,
            },
        },
        ['barrel'] = {
            {
                label = 'Heavy Barrel',
                hash = `COMPONENT_AT_AR_BARREL_02`,
                price = 500,
            },
        },
        ['compensator'] = {
            { label = 'Compensator', hash = `COMPONENT_AT_AR_COMP`, price = 400 },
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
                hash = `COMPONENT_AT_SCOPE_MACRO_02_SMG_MK2`,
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
        ['muzzle'] = {
            {
                label = 'Flat Muzzle',
                hash = `COMPONENT_AT_MUZZLE_01`,
                price = 200,
            },
            {
                label = 'Tactical Muzzle',
                hash = `COMPONENT_AT_MUZZLE_02`,
                price = 250,
            },
            { label = 'Fat Muzzle', hash = `COMPONENT_AT_MUZZLE_03`, price = 300 },
        },
        ['compensator'] = {
            { label = 'Compensator', hash = `COMPONENT_AT_PI_COMP`, price = 400 },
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
        ['muzzle'] = {
            {
                label = 'Flat Muzzle',
                hash = `COMPONENT_AT_MUZZLE_01`,
                price = 150,
            },
            {
                label = 'Tactical Muzzle',
                hash = `COMPONENT_AT_MUZZLE_02`,
                price = 200,
            },
        },
        ['compensator'] = {
            { label = 'Compensator', hash = `COMPONENT_AT_PI_COMP`, price = 300 },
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
        ['muzzle'] = {
            {
                label = 'Flat Muzzle',
                hash = `COMPONENT_AT_MUZZLE_01`,
                price = 150,
            },
            {
                label = 'Tactical Muzzle',
                hash = `COMPONENT_AT_MUZZLE_02`,
                price = 200,
            },
        },
        ['compensator'] = {
            { label = 'Compensator', hash = `COMPONENT_AT_PI_COMP`, price = 300 },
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
            { label = 'Suppressor', hash = `COMPONENT_AT_PI_SUPP`, price = 300 },
        },
        ['magazine'] = {
            {
                label = 'Extended Magazine',
                hash = `COMPONENT_PISTOL_CLIP_02`,
                price = 250,
            },
        },
        ['muzzle'] = {
            {
                label = 'Flat Muzzle',
                hash = `COMPONENT_AT_MUZZLE_01`,
                price = 150,
            },
            {
                label = 'Tactical Muzzle',
                hash = `COMPONENT_AT_MUZZLE_02`,
                price = 200,
            },
        },
        ['compensator'] = {
            { label = 'Compensator', hash = `COMPONENT_AT_PI_COMP`, price = 300 },
        },
    },
    ['weapon_sniperrifle'] = {
        ['suppressor'] = {
            {
                label = 'Tactical Suppressor',
                hash = `COMPONENT_AT_SR_SUPP`,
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
        ['magazine'] = {
            {
                label = 'Extended Magazine',
                hash = `COMPONENT_HEAVYSNIPER_MK2_CLIP_02`,
                price = 500,
            },
        },
        ['muzzle'] = {
            {
                label = 'Flat Muzzle',
                hash = `COMPONENT_AT_MUZZLE_01`,
                price = 300,
            },
            {
                label = 'Tactical Muzzle',
                hash = `COMPONENT_AT_MUZZLE_02`,
                price = 350,
            },
        },
        ['barrel'] = {
            {
                label = 'Heavy Barrel',
                hash = `COMPONENT_AT_SR_BARREL_02`,
                price = 600,
            },
        },
    },
}

Config.ClothingMenu = {
    coords = vec4(963.8196, -3076.0552, 340.2901, 180.0),
}

Config.Safezone = {
    modelHash = `base_platform`,
    coords = vec4(963.8196, -3076.0552, 340.2901, 76.3636),
    scale = 13.5,
    color = { r = 139, g = 69, b = 119, a = 50 },
    markerType = 28,
    blipSprite = 489,
    blipColor = 8,
    blipScale = 1.0,
    blipDisplay = 4,
    blipShortRange = true,
    blipName = 'I Love you',
}

Config.Leaderboard = {
    kills = {
        coords = vec4(954.9576, -3076.6150, 341.8373, 276.3727),
        title = 'TOP KILLS',
        color = { r = 255, g = 215, b = 0, a = 255 },
    },
    deaths = {
        coords = vec4(957.0828, -3069.3525, 341.8373, 228.8048),
        title = 'TOP DEATHS',
        color = { r = 255, g = 0, b = 0, a = 255 },
    },
}
