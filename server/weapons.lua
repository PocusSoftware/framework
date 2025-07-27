function GetPlayerWeapons(source)
    local license = GetLicense(source)
    local result = MySQL.single.await(
        'SELECT weapons_data FROM player_weapons WHERE identifier = ?', {
            license,
        })

    if result and result.weapons_data then
        return json.decode(result.weapons_data)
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
            owned = true,
        })
    end

    SavePlayerWeapons(source, weapons)
    TriggerClientEvent('enty_framework:client:weaponAdded', source, weaponHash,
        ammo or 255, attachments)
end

function RemovePlayerWeapon(source, weaponHash)
    local weapons = GetPlayerWeapons(source)

    for i, weapon in pairs(weapons) do
        if weapon.hash == weaponHash then
            table.remove(weapons, i)
            break
        end
    end

    SavePlayerWeapons(source, weapons)
    TriggerClientEvent('enty_framework:client:weaponRemoved', source, weaponHash)
end

function UpdateWeaponAttachments(source, weaponHash, attachments)
    local weapons = GetPlayerWeapons(source)

    for _, weapon in pairs(weapons) do
        if weapon.hash == weaponHash then
            weapon.attachments = attachments
            break
        end
    end

    SavePlayerWeapons(source, weapons)
    TriggerClientEvent('enty_framework:client:weaponAttachmentsUpdated', source,
        weaponHash, attachments)
end

function PurchaseWeapon(source, weaponHash)
    local license = GetLicense(source)

    local weapon = nil
    for _, w in pairs(Config.WeaponShop.weapons) do
        if w.hash == weaponHash then
            weapon = w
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

    local currentMoney = GetPlayerMoney(source)
    if currentMoney < weapon.price then
        lib.notify(source, {
            title = 'Weapon Shop',
            description = 'Not enough money',
            type = 'error',
        })
        return false
    end

    if RemovePlayerMoney(source, weapon.price) then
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

    for _, weapon in pairs(weapons) do
        ownedWeapons[weapon.hash] = true
    end

    local shopWeapons = {}
    for _, weapon in pairs(Config.WeaponShop.weapons) do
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
        for _, weapon in pairs(weapons) do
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

        local currentMoney = GetPlayerMoney(source)
        if currentMoney < price then
            lib.notify(source, {
                title = 'Weapon Attachments',
                description = 'Not enough money',
                type = 'error',
            })
            return false
        end

        if RemovePlayerMoney(source, price) then
            -- Update the weapon's attachments
            if not weaponData.attachments then
                weaponData.attachments = {}
            end
            weaponData.attachments[attachmentType] = attachmentHash

            -- Save the updated weapon data
            SavePlayerWeapons(source, weapons)

            -- Notify client of the attachment update
            TriggerClientEvent('enty_framework:client:weaponAttachmentsUpdated',
                source, weaponHash, weaponData.attachments)

            return true
        end

        return false
    end)

RegisterNetEvent('enty_framework:requestWeapons', function()
    local weapons = GetPlayerWeapons(source)
    TriggerClientEvent('enty_framework:client:receiveWeapons', source, weapons)
end)
