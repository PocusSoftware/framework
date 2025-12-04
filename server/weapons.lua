local dbMoney = lib.require('server.database.money')
local dbWeapons = lib.require('server.database.weapons')

local AllowedWeapons = {}
local AllowedWeaponsSize = 0
local WeaponData = {}
for i = 1, #Config.WeaponShop.weapons do
    AllowedWeaponsSize = AllowedWeaponsSize + 1
    local weapon = Config.WeaponShop.weapons[i]
    AllowedWeapons[AllowedWeaponsSize] = weapon.hash
    WeaponData[weapon.hash] = weapon
end

local function GiveWeapon(source, weaponHash, ammo, attachments)
    local src = source
    if not src or src == 0 then return end
    if not weaponHash or not AllowedWeapons[weaponHash] then return end
    if not ammo or ammo >= 255 then ammo = 255 end
    if not attachments then attachments = {} end

    local playerWeapons = dbWeapons.GetPlayerWeapons(src)
    if playerWeapons[weaponHash] then return end

    playerWeapons[weaponHash] = {
        hash = weaponHash,
        attachments = attachments,
        ownedAttachments = {},
    }
    local ped = GetPlayerPed(src)
    dbWeapons.SavePlayerWeapons(src, playerWeapons)
    GiveWeaponToPed(ped, weaponHash, ammo, false, false)
    TriggerClientEvent('enty_framework:client:weaponAdded', src, weaponHash, attachments)
end

local function PurchaseWeapon(source, weaponHash)
    local src = source
    if not src or src == 0 then return end
    if not weaponHash or not AllowedWeapons[weaponHash] then return false end

    local weaponInfo = WeaponData[weaponHash]
    if not weaponInfo then return false end

    local currentMoney = dbMoney.GetPlayerMoney(src)
    if not currentMoney then return false end

    if currentMoney < weaponInfo.price then
        lib.notify(src, {
            title = 'Weapon Shop',
            description = 'Not enough money',
            type = 'error',
        })
        return false
    end

    dbMoney.RemovePlayerMoney(src, weaponInfo.price)
    GiveWeapon(src, weaponHash)
    lib.notify(src, {
        title = 'Weapon Shop',
        description = ('Purchased %s for $%s'):format(
            weaponInfo.label,
            weaponInfo.price),
        type = 'success',
    })
    return true
end

local function UpdateWeaponAttachments(source, weaponHash, attachments)
    local src = source
    if not src or src == 0 then return false end
    if not weaponHash or not attachments then return false end

    local playerWeapons = dbWeapons.GetPlayerWeapons(src)
    if not playerWeapons[weaponHash] then return false end

    playerWeapons[weaponHash].attachments = attachments
    dbWeapons.SavePlayerWeapons(src, playerWeapons)
    TriggerClientEvent('enty_framework:client:weaponAttachmentsUpdated', src, weaponHash,
        attachments, playerWeapons[weaponHash].ownedAttachments)
    return true
end

local function PurchaseAttachment(source, weaponHash, attachmentType, attachmentHash, price)
    local src = source
    if not src or src == 0 then return false end
    if not weaponHash or not attachmentType or not attachmentHash then return false end

    local playerWeapons = dbWeapons.GetPlayerWeapons(src)
    if not playerWeapons[weaponHash] then return false end

    if playerWeapons[weaponHash].ownedAttachments and
      playerWeapons[weaponHash].ownedAttachments[attachmentType] and
      playerWeapons[weaponHash].ownedAttachments[attachmentType][tostring(attachmentHash)] then
        return false
    end

    local currentMoney = dbMoney.GetPlayerMoney(src)
    if not currentMoney or currentMoney < price then
        lib.notify(src, {
            title = 'Weapon Attachments',
            description = 'Not enough money',
            type = 'error',
        })
        return false
    end

    dbMoney.RemovePlayerMoney(src, price)

    if not playerWeapons[weaponHash].attachments then
        playerWeapons[weaponHash].attachments = {}
    end
    if not playerWeapons[weaponHash].ownedAttachments then
        playerWeapons[weaponHash].ownedAttachments = {}
    end

    playerWeapons[weaponHash].attachments[attachmentType] = attachmentHash

    if not playerWeapons[weaponHash].ownedAttachments[attachmentType] then
        playerWeapons[weaponHash].ownedAttachments[attachmentType] = {}
    end
    playerWeapons[weaponHash].ownedAttachments[attachmentType][tostring(attachmentHash)] = true

    dbWeapons.SavePlayerWeapons(src, playerWeapons)
    TriggerClientEvent('enty_framework:client:weaponAttachmentsUpdated', src, weaponHash,
        playerWeapons[weaponHash].attachments, playerWeapons[weaponHash].ownedAttachments)
    return true
end

lib.callback.register('enty_framework:purchaseWeapon', function(source, weaponHash)
    return PurchaseWeapon(source, weaponHash)
end)

lib.callback.register('enty_framework:updateWeaponAttachments', function(source, weaponHash, attachments)
    return UpdateWeaponAttachments(source, weaponHash, attachments)
end)

lib.callback.register('enty_framework:purchaseAttachment', function(source, weaponHash, attachmentType, attachmentHash, price)
    return PurchaseAttachment(source, weaponHash, attachmentType, attachmentHash, price)
end)

lib.addCommand('giveweapon', {
    help = 'Give yourself a weapon',
    params = {
        {
            name = 'target',
            type = 'playerId',
            help = 'Target player\'s server id',
        },
        {
            name = 'weapon',
            type = 'string',
            help = 'Weapon to give',
        },
    },
    restricted = 'group.admin',
}, function(_, args)
    local target = args.target
    local weapon = args.weapon
    if not target or not weapon then return end

    GiveWeapon(target, weapon)
end)

return {
    GiveWeapon = GiveWeapon,
    PurchaseWeapon = PurchaseWeapon,
    UpdateWeaponAttachments = UpdateWeaponAttachments,
    PurchaseAttachment = PurchaseAttachment,
}
