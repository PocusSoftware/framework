local dbMoney = lib.require('server.database.money')

function GetPlayerWeapons(source)
    local license = GetLicense(source)
    local result = MySQL.single.await(
        'SELECT weapons_data FROM player_weapons WHERE identifier = ?', {
            license,
        })

    if result and result.weapons_data then
        local weapons = json.decode(result.weapons_data)

        -- Ensure all weapons have ownedAttachments structure (for backwards compatibility)
        for i = 1, #weapons do
            if not weapons[i].ownedAttachments then
                weapons[i].ownedAttachments = {}
            end
        end

        return weapons
    end

    return {}
end

function SavePlayerWeapons(source, weaponsData)
    local license = GetLicense(source)
    local weaponsJson = json.encode(weaponsData)

    MySQL.insert(
        'INSERT INTO player_weapons (identifier, weapons_data, created_at) VALUES (?, ?, NOW()) ON DUPLICATE KEY UPDATE weapons_data = ?, updated_at = NOW()',
        {
            license,
            weaponsJson,
            weaponsJson,
        })
end

function GivePlayerWeapon(source, weaponHash, ammo, attachments)
    local license = GetLicense(source)
    local weapons = GetPlayerWeapons(source)

    -- Check if player already owns this weapon
    local existingWeapon = nil
    for _, weapon in pairs(weapons) do
        if weapon.hash == weaponHash then
            existingWeapon = weapon
            break
        end
    end

    if existingWeapon then
        -- Update existing weapon
        existingWeapon.ammo = ammo or existingWeapon.ammo or 255
        if attachments then
            existingWeapon.attachments = attachments
        end
    else
        -- Add new weapon
        table.insert(weapons, {
            hash = weaponHash,
            ammo = ammo or 255,
            attachments = attachments or {},
            ownedAttachments = {}, -- Initialize owned attachments tracking
            owned = true,
        })
    end

    SavePlayerWeapons(source, weapons)
    TriggerClientEvent('enty_framework:client:weaponAdded', source, weaponHash,
        ammo or 255, attachments)
end

function RemovePlayerWeapon(source, weaponHash)
    local weapons = GetPlayerWeapons(source)

    for i = 1, #weapons do
        if weapons[i].hash == weaponHash then
            table.remove(weapons, i)
            break
        end
    end

    SavePlayerWeapons(source, weapons)
    TriggerClientEvent('enty_framework:client:weaponRemoved', source, weaponHash)
end

function UpdateWeaponAttachments(source, weaponHash, attachments)
    local weapons = GetPlayerWeapons(source)

    for i = 1, #weapons do
        local weapon = weapons[i]
        if weapon.hash == weaponHash then
            weapon.attachments = attachments
            break
        end
    end

    SavePlayerWeapons(source, weapons)

    -- Find the weapon data to send owned attachments too
    local weaponData = nil
    for i = 1, #weapons do
        if weapons[i].hash == weaponHash then
            weaponData = weapons[i]
            break
        end
    end

    TriggerClientEvent('enty_framework:client:weaponAttachmentsUpdated', source,
        weaponHash, attachments, weaponData and weaponData.ownedAttachments or {
        })
end

function PurchaseWeapon(source, weaponHash)
    local license = GetLicense(source)

    local weapon = nil
    for i = 1, #Config.WeaponShop.weapons do
        if Config.WeaponShop.weapons[i].hash == weaponHash then
            weapon = Config.WeaponShop.weapons[i]
            break
        end
    end

    if not weapon then
        lib.notify(source, {
            title = 'Weapon Shop',
            description = 'Weapon not found',
            type = 'error',
        })
        return false
    end

    -- Check if player already owns this weapon
    local weapons = GetPlayerWeapons(source)
    for _, ownedWeapon in pairs(weapons) do
        if ownedWeapon.hash == weaponHash then
            lib.notify(source, {
                title = 'Weapon Shop',
                description = 'You already own this weapon',
                type = 'error',
            })
            return false
        end
    end

    local currentMoney = dbMoney.GetPlayerMoney(source)
    if currentMoney < weapon.price then
        lib.notify(source, {
            title = 'Weapon Shop',
            description = 'Not enough money',
            type = 'error',
        })
        return false
    end

    if dbMoney.RemovePlayerMoney(source, weapon.price) then
        GivePlayerWeapon(source, weaponHash, 255, {})
        lib.notify(source, {
            title = 'Weapon Shop',
            description = ('Purchased %s for $%s'):format(weapon.label,
                weapon.price),
            type = 'success',
        })
        return true
    end

    return false
end

lib.callback.register('enty_framework:getWeaponShop', function(source)
    local weapons = GetPlayerWeapons(source)
    local ownedWeapons = {}

    for i = 1, #weapons do
        ownedWeapons[weapons[i].hash] = true
    end

    local shopWeapons = {}
    for i = 1, #Config.WeaponShop.weapons do
        local weapon = Config.WeaponShop.weapons[i]
        local shopWeapon = {
            name = weapon.name,
            hash = weapon.hash,
            price = weapon.price,
            label = weapon.label,
            owned = ownedWeapons[weapon.hash] or false,
        }
        table.insert(shopWeapons, shopWeapon)
    end

    return shopWeapons
end)

lib.callback.register('enty_framework:getPlayerWeapons', function(source)
    return GetPlayerWeapons(source)
end)

lib.callback.register('enty_framework:purchaseWeapon',
    function(
      source,
      weaponHash)
        return PurchaseWeapon(source, weaponHash)
    end)

lib.callback.register('enty_framework:updateWeaponAttachments',
    function(
      source,
      weaponHash,
      attachments)
        UpdateWeaponAttachments(source, weaponHash, attachments)
        return true
    end)

lib.callback.register('enty_framework:purchaseAttachment',
    function(
      source,
      weaponHash,
      attachmentType,
      attachmentHash,
      price)
        local license = GetLicense(source)

        -- Check if player owns the weapon
        local weapons = GetPlayerWeapons(source)
        local ownsWeapon = false
        local weaponData = nil
        for i = 1, #weapons do
            local weapon = weapons[i]
            if weapon.hash == weaponHash then
                ownsWeapon = true
                weaponData = weapon
                break
            end
        end

        if not ownsWeapon then
            lib.notify(source, {
                title = 'Weapon Attachments',
                description = 'You must own the weapon to purchase attachments',
                type = 'error',
            })
            return false
        end

        -- Check if attachment is already owned
        if weaponData and weaponData.ownedAttachments and
          weaponData.ownedAttachments[attachmentType] and
          weaponData.ownedAttachments[attachmentType][tostring(attachmentHash)] then
            lib.notify(source, {
                title = 'Weapon Attachments',
                description = 'You already own this attachment',
                type = 'error',
            })
            return false
        end

        local currentMoney = GetPlayerMoney(source)
        if currentMoney < price then
            lib.notify(source, {
                title = 'Weapon Attachments',
                description = 'Not enough money',
                type = 'error',
            })
            return false
        end

        if dbMoney.RemovePlayerMoney(source, price) then
            -- Update the weapon's attachments
            if weaponData and not weaponData.attachments then
                weaponData.attachments = {}
            end
            if weaponData and not weaponData.ownedAttachments then
                weaponData.ownedAttachments = {}
            end
            if weaponData and weaponData.attachments then
                weaponData.attachments[attachmentType] = attachmentHash
            end
            -- Track owned attachments separately so they don't need to be repurchased
            if weaponData and weaponData.ownedAttachments then
                if not weaponData.ownedAttachments[attachmentType] then
                    weaponData.ownedAttachments[attachmentType] = {}
                end
                weaponData.ownedAttachments[attachmentType][tostring(attachmentHash)] = true
            end

            -- Save the updated weapon data
            SavePlayerWeapons(source, weapons)

            -- Notify client of the attachment update with complete weapon data
            TriggerClientEvent('enty_framework:client:weaponAttachmentsUpdated',
                source, weaponHash, weaponData and weaponData.attachments or {},
                weaponData and weaponData.ownedAttachments or {
                })

            return true
        end

        return false
    end)

RegisterNetEvent('enty_framework:requestWeapons', function()
    local weapons = GetPlayerWeapons(source)
    TriggerClientEvent('enty_framework:client:receiveWeapons', source, weapons)
end)
