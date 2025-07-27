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
            table.insert(values, {
                label = attachment.label,
                value = attachment.hash,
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

function ApplyWeaponAttachments(weaponHash, attachments)
    local playerPed = PlayerPedId()
    local weaponHashNum = GetHashKey(weaponHash)

    -- Debug logging
    print('Applying attachments for weapon:', weaponHash)
    print('Attachments:', json.encode(attachments))

    -- Apply each attachment
    for attachmentType, attachmentHash in pairs(attachments) do
        if attachmentHash >= 0 then
            print('Applying attachment:', attachmentType, 'hash:', attachmentHash)
            local success = GiveWeaponComponentToPed(playerPed, weaponHashNum,
                chmentHash)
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
