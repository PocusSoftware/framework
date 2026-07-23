return {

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
    },

}
