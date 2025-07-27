local playerWeapons = {}

RegisterCommand('weaponshop', function()
    OpenWeaponShop()
end, false)

RegisterKeyMapping('weaponshop', 'Open Weapon Shop', 'keyboard', 'F6')

function OpenWeaponShop()
    lib.callback('enty_framework:getWeaponShop', false, function(weapons)
        if not weapons then return end

        local options = {}
        for _, weapon in pairs(weapons) do
            if weapon.owned then
                table.insert(options, {
                    title = weapon.label,
                    description = 'OWNED - Click to manage attachments',
                    onSelect = function()
                        OpenWeaponAttachments(weapon)
                    end,
                })
            else
                table.insert(options, {
                    title = weapon.label,
                    description = ('Price: $%s'):format(weapon.price),
                    onSelect = function()
                        PurchaseWeapon(weapon.hash, weapon.price, weapon.label)
                    end,
                })
            end
        end

        lib.registerContext({
            id = 'weapon_shop',
            title = 'Weapon Shop',
            options = options,
        })

        lib.showContext('weapon_shop')
    end)
end

function OpenWeaponAttachments(weapon)
    local weaponData = GetPlayerWeaponData(weapon.hash)
    if not weaponData then return end

    local attachmentOptions = {
        {
            title = 'Go Back',
            description = 'Return to weapon shop',
            onSelect = function()
                OpenWeaponShop()
            end,
        },
    }

    -- Add attachment options based on weapon type
    local attachments = GetWeaponAttachments(weapon.hash)
    for attachmentType, attachmentData in pairs(attachments) do
        local currentAttachment = weaponData.attachments[attachmentType] or -1
        local values = {}

        -- Add "None" option
        table.insert(values, {
            label = 'None',
            value = -1,
        })

        -- Add available attachments
        for _, attachment in pairs(attachmentData) do
            -- Convert component hash to string name for storage
            local componentName = GetComponentNameFromHash(attachment.hash)
            table.insert(values, {
                label = attachment.label,
                value = componentName,
                price = attachment.price,
            })
        end

        table.insert(attachmentOptions, {
            title = attachmentType:gsub('^%l', string.upper),
            description = 'Select attachment',
            onSelect = function()
                OpenAttachmentSelector(weapon.hash, attachmentType, values,
                    currentAttachment)
            end,
        })
    end

    lib.registerContext({
        id = 'weapon_attachments',
        title = weapon.label .. ' - Attachments',
        menu = 'weapon_shop',
        options = attachmentOptions,
    })

    lib.showContext('weapon_attachments')
end

function OpenAttachmentSelector(weaponHash, attachmentType, values, currentValue)
    local options = {
        {
            title = 'Go Back',
            description = 'Return to attachments',
            onSelect = function()
                local weaponData = GetPlayerWeaponData(weaponHash)
                if weaponData then
                    local weapon = {
                        hash = weaponHash,
                        label = GetWeaponLabel(weaponHash),
                    }
                    OpenWeaponAttachments(weapon)
                end
            end,
        },
    }

    for _, value in pairs(values) do
        local isSelected = value.value == currentValue
        local description = isSelected and 'Currently equipped' or
            'Click to equip'

        if value.price and value.price > 0 then
            description = isSelected and 'Currently equipped' or
                ('Price: $' .. value.price)
        end

        table.insert(options, {
            title = value.label,
            description = description,
            onSelect = function()
                if value.price and value.price > 0 and not isSelected then
                    PurchaseAttachment(weaponHash, attachmentType, value.value,
                        value.price, value.label)
                else
                    UpdateWeaponAttachment(weaponHash, attachmentType,
                        value.value)
                end
            end,
        })
    end

    lib.registerContext({
        id = 'attachment_selector',
        title = attachmentType:gsub('^%l', string.upper),
        menu = 'weapon_attachments',
        options = options,
    })

    lib.showContext('attachment_selector')
end

function UpdateWeaponAttachment(weaponHash, attachmentType, attachmentHash)
    local weaponData = GetPlayerWeaponData(weaponHash)
    if not weaponData then return end

    weaponData.attachments[attachmentType] = attachmentHash

    lib.callback('enty_framework:updateWeaponAttachments', false,
        function(
            success)
            if success then
                HandleWeaponStorageChange(weaponHash)
                lib.notify({
                    title = 'Weapon Attachments',
                    description = 'Attachment updated successfully',
                    type = 'success',
                })
            end
        end, weaponHash, weaponData.attachments)
end

function GetPlayerWeaponData(weaponHash)
    for _, weapon in pairs(playerWeapons) do
        if weapon.hash == weaponHash then
            return weapon
        end
    end
    return nil
end

function GetWeaponLabel(weaponHash)
    for _, weapon in pairs(Config.WeaponShop.weapons) do
        if weapon.hash == weaponHash then
            return weapon.label
        end
    end
    return weaponHash
end

function GetWeaponAttachments(weaponHash)
    return Config.WeaponAttachments[weaponHash] or {}
end

-- Convert component hash to string name
function GetComponentNameFromHash(componentHash)
    local componentNames = {
        -- Pistol Components
        [`COMPONENT_AT_PI_FLSH`] = 'COMPONENT_AT_PI_FLSH',
        [`COMPONENT_AT_PI_SUPP`] = 'COMPONENT_AT_PI_SUPP',
        [`COMPONENT_AT_PI_SUPP_02`] = 'COMPONENT_AT_PI_SUPP_02',
        [`COMPONENT_AT_PI_COMP`] = 'COMPONENT_AT_PI_COMP',
        [`COMPONENT_AT_PI_RAIL`] = 'COMPONENT_AT_PI_RAIL',
        [`COMPONENT_AT_PI_CLIP_02`] = 'COMPONENT_AT_PI_CLIP_02',
        [`COMPONENT_AT_PI_CLIP_03`] = 'COMPONENT_AT_PI_CLIP_03',

        -- Assault Rifle Components
        [`COMPONENT_AT_AR_FLSH`] = 'COMPONENT_AT_AR_FLSH',
        [`COMPONENT_AT_AR_SUPP`] = 'COMPONENT_AT_AR_SUPP',
        [`COMPONENT_AT_AR_SUPP_02`] = 'COMPONENT_AT_AR_SUPP_02',
        [`COMPONENT_AT_AR_AFGRIP`] = 'COMPONENT_AT_AR_AFGRIP',
        [`COMPONENT_AT_AR_CLIP_02`] = 'COMPONENT_AT_AR_CLIP_02',
        [`COMPONENT_AT_AR_CLIP_03`] = 'COMPONENT_AT_AR_CLIP_03',
        [`COMPONENT_AT_AR_COMP`] = 'COMPONENT_AT_AR_COMP',
        [`COMPONENT_AT_AR_RAIL`] = 'COMPONENT_AT_AR_RAIL',

        -- Sniper Rifle Components
        [`COMPONENT_AT_SR_SUPP`] = 'COMPONENT_AT_SR_SUPP',
        [`COMPONENT_AT_SR_SUPP_03`] = 'COMPONENT_AT_SR_SUPP_03',
        [`COMPONENT_AT_SR_CLIP_02`] = 'COMPONENT_AT_SR_CLIP_02',
        [`COMPONENT_AT_SR_SCOPE`] = 'COMPONENT_AT_SR_SCOPE',
        [`COMPONENT_AT_SR_SCOPE_02`] = 'COMPONENT_AT_SR_SCOPE_02',

        -- SMG Components
        [`COMPONENT_AT_SMG_FLSH`] = 'COMPONENT_AT_SMG_FLSH',
        [`COMPONENT_AT_SMG_SUPP`] = 'COMPONENT_AT_SMG_SUPP',
        [`COMPONENT_AT_SMG_CLIP_02`] = 'COMPONENT_AT_SMG_CLIP_02',
        [`COMPONENT_AT_SMG_CLIP_03`] = 'COMPONENT_AT_SMG_CLIP_03',
        [`COMPONENT_AT_SMG_SCOPE`] = 'COMPONENT_AT_SMG_SCOPE',
        [`COMPONENT_AT_SMG_RAIL`] = 'COMPONENT_AT_SMG_RAIL',

        -- Shotgun Components
        [`COMPONENT_AT_SG_FLSH`] = 'COMPONENT_AT_SG_FLSH',
        [`COMPONENT_AT_SG_SUPP`] = 'COMPONENT_AT_SG_SUPP',
        [`COMPONENT_AT_SG_CLIP_02`] = 'COMPONENT_AT_SG_CLIP_02',
        [`COMPONENT_AT_SG_SCOPE`] = 'COMPONENT_AT_SG_SCOPE',

        -- LMG Components
        [`COMPONENT_AT_LMG_FLSH`] = 'COMPONENT_AT_LMG_FLSH',
        [`COMPONENT_AT_LMG_SUPP`] = 'COMPONENT_AT_LMG_SUPP',
        [`COMPONENT_AT_LMG_CLIP_02`] = 'COMPONENT_AT_LMG_CLIP_02',
        [`COMPONENT_AT_LMG_CLIP_03`] = 'COMPONENT_AT_LMG_CLIP_03',
        [`COMPONENT_AT_LMG_SCOPE`] = 'COMPONENT_AT_LMG_SCOPE',
        [`COMPONENT_AT_LMG_RAIL`] = 'COMPONENT_AT_LMG_RAIL',

        -- Scope Components
        [`COMPONENT_AT_SCOPE_MACRO`] = 'COMPONENT_AT_SCOPE_MACRO',
        [`COMPONENT_AT_SCOPE_SMALL`] = 'COMPONENT_AT_SCOPE_SMALL',
        [`COMPONENT_AT_SCOPE_MEDIUM`] = 'COMPONENT_AT_SCOPE_MEDIUM',
        [`COMPONENT_AT_SCOPE_LARGE`] = 'COMPONENT_AT_SCOPE_LARGE',
        [`COMPONENT_AT_SCOPE_MAX`] = 'COMPONENT_AT_SCOPE_MAX',
        [`COMPONENT_AT_SCOPE_TINY`] = 'COMPONENT_AT_SCOPE_TINY',
        [`COMPONENT_AT_SCOPE_MACRO_02`] = 'COMPONENT_AT_SCOPE_MACRO_02',
        [`COMPONENT_AT_SCOPE_SMALL_02`] = 'COMPONENT_AT_SCOPE_SMALL_02',
        [`COMPONENT_AT_SCOPE_MEDIUM_02`] = 'COMPONENT_AT_SCOPE_MEDIUM_02',
        [`COMPONENT_AT_SCOPE_LARGE_02`] = 'COMPONENT_AT_SCOPE_LARGE_02',
        [`COMPONENT_AT_SCOPE_MAX_02`] = 'COMPONENT_AT_SCOPE_MAX_02',
        [`COMPONENT_AT_SCOPE_TINY_02`] = 'COMPONENT_AT_SCOPE_TINY_02',

        -- Muzzle Components
        [`COMPONENT_AT_MUZZLE_01`] = 'COMPONENT_AT_MUZZLE_01',
        [`COMPONENT_AT_MUZZLE_02`] = 'COMPONENT_AT_MUZZLE_02',
        [`COMPONENT_AT_MUZZLE_03`] = 'COMPONENT_AT_MUZZLE_03',
        [`COMPONENT_AT_MUZZLE_04`] = 'COMPONENT_AT_MUZZLE_04',
        [`COMPONENT_AT_MUZZLE_05`] = 'COMPONENT_AT_MUZZLE_05',
        [`COMPONENT_AT_MUZZLE_06`] = 'COMPONENT_AT_MUZZLE_06',
        [`COMPONENT_AT_MUZZLE_07`] = 'COMPONENT_AT_MUZZLE_07',
        [`COMPONENT_AT_MUZZLE_08`] = 'COMPONENT_AT_MUZZLE_08',
        [`COMPONENT_AT_MUZZLE_09`] = 'COMPONENT_AT_MUZZLE_09',

        -- Barrel Components
        [`COMPONENT_AT_BP_BARREL_01`] = 'COMPONENT_AT_BP_BARREL_01',
        [`COMPONENT_AT_BP_BARREL_02`] = 'COMPONENT_AT_BP_BARREL_02',
        [`COMPONENT_AT_AR_BARREL_01`] = 'COMPONENT_AT_AR_BARREL_01',
        [`COMPONENT_AT_AR_BARREL_02`] = 'COMPONENT_AT_AR_BARREL_02',
        [`COMPONENT_AT_SR_BARREL_01`] = 'COMPONENT_AT_SR_BARREL_01',
        [`COMPONENT_AT_SR_BARREL_02`] = 'COMPONENT_AT_SR_BARREL_02',
        [`COMPONENT_AT_SMG_BARREL_01`] = 'COMPONENT_AT_SMG_BARREL_01',
        [`COMPONENT_AT_SMG_BARREL_02`] = 'COMPONENT_AT_SMG_BARREL_02',
        [`COMPONENT_AT_SG_BARREL_01`] = 'COMPONENT_AT_SG_BARREL_01',
        [`COMPONENT_AT_SG_BARREL_02`] = 'COMPONENT_AT_SG_BARREL_02',
        [`COMPONENT_AT_LMG_BARREL_01`] = 'COMPONENT_AT_LMG_BARREL_01',
        [`COMPONENT_AT_LMG_BARREL_02`] = 'COMPONENT_AT_LMG_BARREL_02',

        -- Magazine Components
        [`COMPONENT_APPISTOL_CLIP_02`] = 'COMPONENT_APPISTOL_CLIP_02',
        [`COMPONENT_PISTOL_CLIP_02`] = 'COMPONENT_PISTOL_CLIP_02',
        [`COMPONENT_PISTOL_CLIP_03`] = 'COMPONENT_PISTOL_CLIP_03',
        [`COMPONENT_COMBATPISTOL_CLIP_02`] = 'COMPONENT_COMBATPISTOL_CLIP_02',
        [`COMPONENT_COMBATPISTOL_CLIP_03`] = 'COMPONENT_COMBATPISTOL_CLIP_03',
        [`COMPONENT_PISTOL50_CLIP_02`] = 'COMPONENT_PISTOL50_CLIP_02',
        [`COMPONENT_PISTOL50_CLIP_03`] = 'COMPONENT_PISTOL50_CLIP_03',
        [`COMPONENT_SNSPISTOL_CLIP_02`] = 'COMPONENT_SNSPISTOL_CLIP_02',
        [`COMPONENT_HEAVYPISTOL_CLIP_02`] = 'COMPONENT_HEAVYPISTOL_CLIP_02',
        [`COMPONENT_HEAVYPISTOL_CLIP_03`] = 'COMPONENT_HEAVYPISTOL_CLIP_03',
        [`COMPONENT_VINTAGEPISTOL_CLIP_02`] = 'COMPONENT_VINTAGEPISTOL_CLIP_02',
        [`COMPONENT_MARKSMANPISTOL_CLIP_02`] = 'COMPONENT_MARKSMANPISTOL_CLIP_02',
        [`COMPONENT_MICROSMG_CLIP_02`] = 'COMPONENT_MICROSMG_CLIP_02',
        [`COMPONENT_MICROSMG_CLIP_03`] = 'COMPONENT_MICROSMG_CLIP_03',
        [`COMPONENT_SMG_CLIP_02`] = 'COMPONENT_SMG_CLIP_02',
        [`COMPONENT_SMG_CLIP_03`] = 'COMPONENT_SMG_CLIP_03',
        [`COMPONENT_ASSAULTSMG_CLIP_02`] = 'COMPONENT_ASSAULTSMG_CLIP_02',
        [`COMPONENT_ASSAULTSMG_CLIP_03`] = 'COMPONENT_ASSAULTSMG_CLIP_03',
        [`COMPONENT_COMBATPDW_CLIP_02`] = 'COMPONENT_COMBATPDW_CLIP_02',
        [`COMPONENT_COMBATPDW_CLIP_03`] = 'COMPONENT_COMBATPDW_CLIP_03',
        [`COMPONENT_GUSENBERG_CLIP_02`] = 'COMPONENT_GUSENBERG_CLIP_02',
        [`COMPONENT_ASSAULTRIFLE_CLIP_02`] = 'COMPONENT_ASSAULTRIFLE_CLIP_02',
        [`COMPONENT_ASSAULTRIFLE_CLIP_03`] = 'COMPONENT_ASSAULTRIFLE_CLIP_03',
        [`COMPONENT_CARBINERIFLE_CLIP_02`] = 'COMPONENT_CARBINERIFLE_CLIP_02',
        [`COMPONENT_CARBINERIFLE_CLIP_03`] = 'COMPONENT_CARBINERIFLE_CLIP_03',
        [`COMPONENT_ADVANCEDRIFLE_CLIP_02`] = 'COMPONENT_ADVANCEDRIFLE_CLIP_02',
        [`COMPONENT_ADVANCEDRIFLE_CLIP_03`] = 'COMPONENT_ADVANCEDRIFLE_CLIP_03',
        [`COMPONENT_SPECIALCARBINE_CLIP_02`] = 'COMPONENT_SPECIALCARBINE_CLIP_02',
        [`COMPONENT_SPECIALCARBINE_CLIP_03`] = 'COMPONENT_SPECIALCARBINE_CLIP_03',
        [`COMPONENT_BULLPUPRIFLE_CLIP_02`] = 'COMPONENT_BULLPUPRIFLE_CLIP_02',
        [`COMPONENT_BULLPUPRIFLE_CLIP_03`] = 'COMPONENT_BULLPUPRIFLE_CLIP_03',
        [`COMPONENT_COMPACTRIFLE_CLIP_02`] = 'COMPONENT_COMPACTRIFLE_CLIP_02',
        [`COMPONENT_COMPACTRIFLE_CLIP_03`] = 'COMPONENT_COMPACTRIFLE_CLIP_03',
        [`COMPONENT_MILITARYRIFLE_CLIP_02`] = 'COMPONENT_MILITARYRIFLE_CLIP_02',
        [`COMPONENT_MILITARYRIFLE_CLIP_03`] = 'COMPONENT_MILITARYRIFLE_CLIP_03',
        [`COMPONENT_HEAVYRIFLE_CLIP_02`] = 'COMPONENT_HEAVYRIFLE_CLIP_02',
        [`COMPONENT_HEAVYRIFLE_CLIP_03`] = 'COMPONENT_HEAVYRIFLE_CLIP_03',
        [`COMPONENT_MG_CLIP_02`] = 'COMPONENT_MG_CLIP_02',
        [`COMPONENT_MG_CLIP_03`] = 'COMPONENT_MG_CLIP_03',
        [`COMPONENT_COMBATMG_CLIP_02`] = 'COMPONENT_COMBATMG_CLIP_02',
        [`COMPONENT_COMBATMG_CLIP_03`] = 'COMPONENT_COMBATMG_CLIP_03',
        [`COMPONENT_GUSENBERG_CLIP_02`] = 'COMPONENT_GUSENBERG_CLIP_02',
        [`COMPONENT_PUMPSHOTGUN_CLIP_02`] = 'COMPONENT_PUMPSHOTGUN_CLIP_02',
        [`COMPONENT_SWEEPERSHOTGUN_CLIP_02`] = 'COMPONENT_SWEEPERSHOTGUN_CLIP_02',
        [`COMPONENT_ASSAULTSHOTGUN_CLIP_02`] = 'COMPONENT_ASSAULTSHOTGUN_CLIP_02',
        [`COMPONENT_ASSAULTSHOTGUN_CLIP_03`] = 'COMPONENT_ASSAULTSHOTGUN_CLIP_03',
        [`COMPONENT_BULLPUPSHOTGUN_CLIP_02`] = 'COMPONENT_BULLPUPSHOTGUN_CLIP_02',
        [`COMPONENT_BULLPUPSHOTGUN_CLIP_03`] = 'COMPONENT_BULLPUPSHOTGUN_CLIP_03',
        [`COMPONENT_HEAVYSHOTGUN_CLIP_02`] = 'COMPONENT_HEAVYSHOTGUN_CLIP_02',
        [`COMPONENT_HEAVYSHOTGUN_CLIP_03`] = 'COMPONENT_HEAVYSHOTGUN_CLIP_03',
        [`COMPONENT_SNIPERRIFLE_CLIP_02`] = 'COMPONENT_SNIPERRIFLE_CLIP_02',
        [`COMPONENT_HEAVYSNIPER_CLIP_02`] = 'COMPONENT_HEAVYSNIPER_CLIP_02',
        [`COMPONENT_HEAVYSNIPER_MK2_CLIP_02`] =
        'COMPONENT_HEAVYSNIPER_MK2_CLIP_02',
        [`COMPONENT_MARKSMANRIFLE_CLIP_02`] = 'COMPONENT_MARKSMANRIFLE_CLIP_02',
        [`COMPONENT_MARKSMANRIFLE_CLIP_03`] = 'COMPONENT_MARKSMANRIFLE_CLIP_03',

        -- MK2 Weapon Components
        [`COMPONENT_PISTOL_MK2_CLIP_02`] = 'COMPONENT_PISTOL_MK2_CLIP_02',
        [`COMPONENT_PISTOL_MK2_CLIP_TRACER`] = 'COMPONENT_PISTOL_MK2_CLIP_TRACER',
        [`COMPONENT_PISTOL_MK2_CLIP_FMJ`] = 'COMPONENT_PISTOL_MK2_CLIP_FMJ',
        [`COMPONENT_PISTOL_MK2_CLIP_HOLLOWPOINT`] =
        'COMPONENT_PISTOL_MK2_CLIP_HOLLOWPOINT',
        [`COMPONENT_PISTOL_MK2_CLIP_INCENDIARY`] =
        'COMPONENT_PISTOL_MK2_CLIP_INCENDIARY',
        [`COMPONENT_PISTOL_MK2_CAMO`] = 'COMPONENT_PISTOL_MK2_CAMO',
        [`COMPONENT_PISTOL_MK2_CAMO_02`] = 'COMPONENT_PISTOL_MK2_CAMO_02',
        [`COMPONENT_PISTOL_MK2_CAMO_03`] = 'COMPONENT_PISTOL_MK2_CAMO_03',
        [`COMPONENT_PISTOL_MK2_CAMO_04`] = 'COMPONENT_PISTOL_MK2_CAMO_04',
        [`COMPONENT_PISTOL_MK2_CAMO_05`] = 'COMPONENT_PISTOL_MK2_CAMO_05',
        [`COMPONENT_PISTOL_MK2_CAMO_06`] = 'COMPONENT_PISTOL_MK2_CAMO_06',
        [`COMPONENT_PISTOL_MK2_CAMO_07`] = 'COMPONENT_PISTOL_MK2_CAMO_07',
        [`COMPONENT_PISTOL_MK2_CAMO_08`] = 'COMPONENT_PISTOL_MK2_CAMO_08',
        [`COMPONENT_PISTOL_MK2_CAMO_09`] = 'COMPONENT_PISTOL_MK2_CAMO_09',
        [`COMPONENT_PISTOL_MK2_CAMO_10`] = 'COMPONENT_PISTOL_MK2_CAMO_10',
        [`COMPONENT_PISTOL_MK2_CAMO_IND_01`] = 'COMPONENT_PISTOL_MK2_CAMO_IND_01',

        -- Special Components
        [`COMPONENT_AT_AR_RAILCOVER_01`] = 'COMPONENT_AT_AR_RAILCOVER_01',
        [`COMPONENT_AT_AR_RAILCOVER_02`] = 'COMPONENT_AT_AR_RAILCOVER_02',
        [`COMPONENT_AT_AR_RAILCOVER_03`] = 'COMPONENT_AT_AR_RAILCOVER_03',
        [`COMPONENT_AT_SCOPE_MACRO_02_MK2`] = 'COMPONENT_AT_SCOPE_MACRO_02_MK2',
        [`COMPONENT_AT_SCOPE_SMALL_MK2`] = 'COMPONENT_AT_SCOPE_SMALL_MK2',
        [`COMPONENT_AT_SCOPE_SMALL_SMG_MK2`] = 'COMPONENT_AT_SCOPE_SMALL_SMG_MK2',
        [`COMPONENT_AT_SCOPE_MEDIUM_MK2`] = 'COMPONENT_AT_SCOPE_MEDIUM_MK2',
        [`COMPONENT_AT_SCOPE_LARGE_FIXED_ZOOM_MK2`] =
        'COMPONENT_AT_SCOPE_LARGE_FIXED_ZOOM_MK2',
        [`COMPONENT_AT_AR_SUPP_03`] = 'COMPONENT_AT_AR_SUPP_03',
        [`COMPONENT_AT_SR_SUPP_03`] = 'COMPONENT_AT_SR_SUPP_03',
        [`COMPONENT_AT_PI_SUPP_03`] = 'COMPONENT_AT_PI_SUPP_03',
        [`COMPONENT_AT_SMG_SUPP_03`] = 'COMPONENT_AT_SMG_SUPP_03',
        [`COMPONENT_AT_SG_SUPP_03`] = 'COMPONENT_AT_SG_SUPP_03',
        [`COMPONENT_AT_LMG_SUPP_03`] = 'COMPONENT_AT_LMG_SUPP_03',
        [`COMPONENT_AT_AR_CLIP_04`] = 'COMPONENT_AT_AR_CLIP_04',
        [`COMPONENT_AT_SR_CLIP_04`] = 'COMPONENT_AT_SR_CLIP_04',
        [`COMPONENT_AT_PI_CLIP_04`] = 'COMPONENT_AT_PI_CLIP_04',
        [`COMPONENT_AT_SMG_CLIP_04`] = 'COMPONENT_AT_SMG_CLIP_04',
        [`COMPONENT_AT_SG_CLIP_04`] = 'COMPONENT_AT_SG_CLIP_04',
        [`COMPONENT_AT_LMG_CLIP_04`] = 'COMPONENT_AT_LMG_CLIP_04',
        [`COMPONENT_AT_AR_AFGRIP_02`] = 'COMPONENT_AT_AR_AFGRIP_02',
        [`COMPONENT_AT_AR_AFGRIP_03`] = 'COMPONENT_AT_AR_AFGRIP_03',
        [`COMPONENT_AT_AR_AFGRIP_04`] = 'COMPONENT_AT_AR_AFGRIP_04',
        [`COMPONENT_AT_AR_AFGRIP_05`] = 'COMPONENT_AT_AR_AFGRIP_05',
        [`COMPONENT_AT_AR_AFGRIP_06`] = 'COMPONENT_AT_AR_AFGRIP_06',
        [`COMPONENT_AT_AR_AFGRIP_07`] = 'COMPONENT_AT_AR_AFGRIP_07',
        [`COMPONENT_AT_AR_AFGRIP_08`] = 'COMPONENT_AT_AR_AFGRIP_08',
        [`COMPONENT_AT_AR_AFGRIP_09`] = 'COMPONENT_AT_AR_AFGRIP_09',
        [`COMPONENT_AT_AR_AFGRIP_10`] = 'COMPONENT_AT_AR_AFGRIP_10',
        [`COMPONENT_AT_AR_AFGRIP_11`] = 'COMPONENT_AT_AR_AFGRIP_11',
        [`COMPONENT_AT_AR_AFGRIP_12`] = 'COMPONENT_AT_AR_AFGRIP_12',
        [`COMPONENT_AT_AR_AFGRIP_13`] = 'COMPONENT_AT_AR_AFGRIP_13',
        [`COMPONENT_AT_AR_AFGRIP_14`] = 'COMPONENT_AT_AR_AFGRIP_14',
        [`COMPONENT_AT_AR_AFGRIP_15`] = 'COMPONENT_AT_AR_AFGRIP_15',
        [`COMPONENT_AT_AR_AFGRIP_16`] = 'COMPONENT_AT_AR_AFGRIP_16',
        [`COMPONENT_AT_AR_AFGRIP_17`] = 'COMPONENT_AT_AR_AFGRIP_17',
        [`COMPONENT_AT_AR_AFGRIP_18`] = 'COMPONENT_AT_AR_AFGRIP_18',
        [`COMPONENT_AT_AR_AFGRIP_19`] = 'COMPONENT_AT_AR_AFGRIP_19',
        [`COMPONENT_AT_AR_AFGRIP_20`] = 'COMPONENT_AT_AR_AFGRIP_20',
        [`COMPONENT_AT_AR_AFGRIP_21`] = 'COMPONENT_AT_AR_AFGRIP_21',
        [`COMPONENT_AT_AR_AFGRIP_22`] = 'COMPONENT_AT_AR_AFGRIP_22',
        [`COMPONENT_AT_AR_AFGRIP_23`] = 'COMPONENT_AT_AR_AFGRIP_23',
        [`COMPONENT_AT_AR_AFGRIP_24`] = 'COMPONENT_AT_AR_AFGRIP_24',
        [`COMPONENT_AT_AR_AFGRIP_25`] = 'COMPONENT_AT_AR_AFGRIP_25',
        [`COMPONENT_AT_AR_AFGRIP_26`] = 'COMPONENT_AT_AR_AFGRIP_26',
        [`COMPONENT_AT_AR_AFGRIP_27`] = 'COMPONENT_AT_AR_AFGRIP_27',
        [`COMPONENT_AT_AR_AFGRIP_28`] = 'COMPONENT_AT_AR_AFGRIP_28',
        [`COMPONENT_AT_AR_AFGRIP_29`] = 'COMPONENT_AT_AR_AFGRIP_29',
        [`COMPONENT_AT_AR_AFGRIP_30`] = 'COMPONENT_AT_AR_AFGRIP_30',
        [`COMPONENT_AT_AR_AFGRIP_31`] = 'COMPONENT_AT_AR_AFGRIP_31',
        [`COMPONENT_AT_AR_AFGRIP_32`] = 'COMPONENT_AT_AR_AFGRIP_32',
        [`COMPONENT_AT_AR_AFGRIP_33`] = 'COMPONENT_AT_AR_AFGRIP_33',
        [`COMPONENT_AT_AR_AFGRIP_34`] = 'COMPONENT_AT_AR_AFGRIP_34',
        [`COMPONENT_AT_AR_AFGRIP_35`] = 'COMPONENT_AT_AR_AFGRIP_35',
        [`COMPONENT_AT_AR_AFGRIP_36`] = 'COMPONENT_AT_AR_AFGRIP_36',
        [`COMPONENT_AT_AR_AFGRIP_37`] = 'COMPONENT_AT_AR_AFGRIP_37',
        [`COMPONENT_AT_AR_AFGRIP_38`] = 'COMPONENT_AT_AR_AFGRIP_38',
        [`COMPONENT_AT_AR_AFGRIP_39`] = 'COMPONENT_AT_AR_AFGRIP_39',
        [`COMPONENT_AT_AR_AFGRIP_40`] = 'COMPONENT_AT_AR_AFGRIP_40',
        [`COMPONENT_AT_AR_AFGRIP_41`] = 'COMPONENT_AT_AR_AFGRIP_41',
        [`COMPONENT_AT_AR_AFGRIP_42`] = 'COMPONENT_AT_AR_AFGRIP_42',
        [`COMPONENT_AT_AR_AFGRIP_43`] = 'COMPONENT_AT_AR_AFGRIP_43',
        [`COMPONENT_AT_AR_AFGRIP_44`] = 'COMPONENT_AT_AR_AFGRIP_44',
        [`COMPONENT_AT_AR_AFGRIP_45`] = 'COMPONENT_AT_AR_AFGRIP_45',
        [`COMPONENT_AT_AR_AFGRIP_46`] = 'COMPONENT_AT_AR_AFGRIP_46',
        [`COMPONENT_AT_AR_AFGRIP_47`] = 'COMPONENT_AT_AR_AFGRIP_47',
        [`COMPONENT_AT_AR_AFGRIP_48`] = 'COMPONENT_AT_AR_AFGRIP_48',
        [`COMPONENT_AT_AR_AFGRIP_49`] = 'COMPONENT_AT_AR_AFGRIP_49',
        [`COMPONENT_AT_AR_AFGRIP_50`] = 'COMPONENT_AT_AR_AFGRIP_50',
    }

    return componentNames[componentHash] or tostring(componentHash)
end

-- Define attachment hash mappings for different attachment types
local attachmentHashes = {
    silencer = {
        `COMPONENT_AT_PI_SUPP_02`,
        `COMPONENT_AT_PI_SUPP`,
        `COMPONENT_AT_AR_SUPP_02`,
        `COMPONENT_AT_SR_SUPP`,
        `COMPONENT_AT_AR_SUPP`,
    },
}

function ApplyWeaponAttachments(weaponHash, attachments)
    local playerPed = PlayerPedId()
    local weaponHashNum = GetHashKey(weaponHash)

    -- Debug logging
    print('Applying attachments for weapon:', weaponHash)
    print('Attachments:', json.encode(attachments))

    -- Debug: Check what attachments the weapon can actually accept
    print('=== Checking weapon compatibility ===')
    local weaponAttachments = GetWeaponAttachments(weaponHash)
    for attachmentType, attachmentData in pairs(weaponAttachments) do
        print('Attachment type:', attachmentType)
        for _, attachment in pairs(attachmentData) do
            local isCompatible = DoesWeaponTakeWeaponComponent(weaponHashNum,
                attachment.hash)
            print('  -', attachment.label, 'hash:', attachment.hash,
                'compatible:', isCompatible)
        end
    end
    print('=== End compatibility check ===')

    -- Apply each attachment
    for attachmentType, attachmentHash in pairs(attachments) do
        if attachmentHash ~= -1 then
            print('Applying attachment:', attachmentType, 'hash:', attachmentHash)

            local success = false

            -- Convert string component name back to numeric hash
            local componentHash = GetHashKey(attachmentHash)
            print('Converted to component hash:', componentHash)

            -- Check if weapon can accept this attachment
            if DoesWeaponTakeWeaponComponent(weaponHashNum, componentHash) then
                success = GiveWeaponComponentToPed(playerPed, weaponHashNum,
                    componentHash)
                if success then
                    print('Attachment applied successfully:', attachmentType,
                        'hash:', componentHash)
                else
                    print('Failed to apply attachment:', attachmentType, 'hash:',
                        componentHash)
                end
            else
                print('Weapon does not accept this attachment type:',
                    attachmentType, 'hash:', componentHash)
            end

            print('Attachment result:', success)
        end
    end
end

function PurchaseWeapon(weaponHash, price, label)
    lib.callback('enty_framework:purchaseWeapon', false, function(success)
        if success then
            lib.notify({
                title = 'Weapon Shop',
                description = ('Purchased %s for $%s'):format(label, price),
                type = 'success',
            })
            LoadPlayerWeapons() -- Reload weapons to update the shop
        end
    end, weaponHash)
end

function PurchaseAttachment(
    weaponHash,
    attachmentType,
    attachmentHash,
    price,
    label)
    lib.callback('enty_framework:purchaseAttachment', false, function(success)
        if success then
            lib.notify({
                title = 'Weapon Attachments',
                description = ('Purchased %s for $%s'):format(label, price),
                type = 'success',
            })
            -- Server will handle the attachment update and send the event
        end
    end, weaponHash, attachmentType, attachmentHash, price)
end

function LoadPlayerWeapons()
    lib.callback('enty_framework:getPlayerWeapons', false, function(weapons)
        playerWeapons = weapons or {}
        LoadAllWeapons()
    end)
end

function GiveWeaponToPlayer(weaponHash, ammo, attachments)
    GiveWeaponToPed(cache.ped, GetHashKey(weaponHash), ammo or 255, false, true)
end

function RemoveWeaponFromPlayer(weaponHash)
    RemoveWeaponFromPed(cache.ped, GetHashKey(weaponHash))
end

function LoadAllWeapons()
    for _, weapon in pairs(playerWeapons) do
        GiveWeaponToPlayer(weapon.hash, weapon.ammo, weapon.attachments)
    end
end

-- Function to apply attachments when weapon is equipped
function ApplyAttachmentsOnEquip(weaponHash)
    local weaponData = GetPlayerWeaponData(weaponHash)
    if weaponData and weaponData.attachments then
        -- Small delay to ensure weapon is fully equipped
        SetTimeout(50, function()
            ApplyWeaponAttachments(weaponHash, weaponData.attachments)
        end)
    end
end

-- Function to handle weapon changes in storage
function HandleWeaponStorageChange(weaponHash)
    local playerPed = PlayerPedId()
    local currentWeapon = GetSelectedPedWeapon(playerPed)
    local weaponHashNum = GetHashKey(weaponHash)

    -- If the changed weapon is currently equipped, re-equip it to apply new attachments
    if currentWeapon == weaponHashNum then
        local weaponData = GetPlayerWeaponData(weaponHash)
        if weaponData then
            -- Remove and re-add the weapon to refresh attachments
            RemoveWeaponFromPed(playerPed, weaponHashNum)
            GiveWeaponToPed(playerPed, weaponHashNum, weaponData.ammo or 255,
                false, true)
            ApplyAttachmentsOnEquip(weaponHash)
        end
    end
end

RegisterNetEvent('enty_framework:client:weaponAdded',
    function(
        weaponHash,
        ammo,
        attachments)
        local existingWeapon = nil
        for _, weapon in pairs(playerWeapons) do
            if weapon.hash == weaponHash then
                existingWeapon = weapon
                break
            end
        end

        if existingWeapon then
            existingWeapon.ammo = ammo
            if attachments then
                existingWeapon.attachments = attachments
            end
        else
            table.insert(playerWeapons, {
                hash = weaponHash,
                ammo = ammo,
                attachments = attachments or {},
                owned = true,
            })
        end

        GiveWeaponToPlayer(weaponHash, ammo, attachments)
    end)

RegisterNetEvent('enty_framework:client:weaponRemoved', function(weaponHash)
    for i, weapon in pairs(playerWeapons) do
        if weapon.hash == weaponHash then
            table.remove(playerWeapons, i)
            RemoveWeaponFromPlayer(weaponHash)
            break
        end
    end
end)

RegisterNetEvent('enty_framework:client:weaponAttachmentsUpdated',
    function(
        weaponHash,
        attachments)
        for _, weapon in pairs(playerWeapons) do
            if weapon.hash == weaponHash then
                weapon.attachments = attachments
                HandleWeaponStorageChange(weaponHash)
                break
            end
        end
    end)

RegisterNetEvent('enty_framework:client:receiveWeapons', function(weapons)
    playerWeapons = weapons or {}
    LoadAllWeapons()
end)

AddEventHandler('onResourceStart', function(resourceName)
    if resourceName == GetCurrentResourceName() then
        Wait(1000)
        LoadPlayerWeapons()
    end
end)

CreateThread(function()
    Wait(1000)
    LoadPlayerWeapons()
    LoadAllWeapons()
end)

RegisterNetEvent('enty_framework:playerDead', function()
    LoadAllWeapons()
end)

-- Use ox_lib's onCache to monitor weapon changes
lib.onCache('weapon', function(value)
    print(value)
    if value then
        -- Convert weapon hash to string format for lookup
        local weaponHash = nil
        for _, weapon in pairs(playerWeapons) do
            print(weapon.hash, value)
            if GetHashKey(weapon.hash) == value then
                weaponHash = weapon.hash
                break
            end
        end

        if weaponHash then
            print('Applying attachments')
            ApplyAttachmentsOnEquip(weaponHash)
        end
    end
end)
