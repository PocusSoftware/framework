local dbMoney = elib.require('server.database.money')
local dbWeapons = elib.require('server.database.weapons')
local Config = elib.require('shared.config')

local WeaponData = {}
for i = 1, #Config.WeaponShop.weapons do
    local weapon = Config.WeaponShop.weapons[i]
    WeaponData[weapon.hash] = weapon
end

---@param source integer
---@param weaponHash string|integer
---@param ammo integer|nil
---@param attachments table|nil
local function GiveWeapon(source, weaponHash, ammo, attachments)
    local src = source
    if not src or src == 0 then return end
    if not weaponHash or not WeaponData[weaponHash] then return end
    if not ammo or ammo >= 255 then ammo = 255 end
    if not attachments then attachments = {} end

    local playerWeapons = dbWeapons.GetPlayerWeapons(src)
    if playerWeapons[weaponHash] then return end

    playerWeapons[weaponHash] = {
        hash = weaponHash,
        attachments = attachments,
        ownedAttachments = {},
    }
    local ped = GetPlayerPed(tostring(src))
    dbWeapons.SavePlayerWeapons(src, playerWeapons)
    GiveWeaponToPed(ped, weaponHash, ammo, false, false)
    TriggerClientEvent('pocus_framework:client:weaponAdded', src, weaponHash, attachments)
end

---@param source integer
---@param weaponHash string|integer
---@return boolean
local function PurchaseWeapon(source, weaponHash)
    local src = source
    if not src or src == 0 then return false end
    if not weaponHash or not WeaponData[weaponHash] then return false end

    local weaponInfo = WeaponData[weaponHash]
    if not weaponInfo then return false end

    local playerWeapons = dbWeapons.GetPlayerWeapons(src)
    if playerWeapons[weaponHash] then
        lib.notify(src, {
            title = 'Weapon Shop',
            description = 'You already own this weapon',
            type = 'error',
        })
        return false
    end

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

---@param source integer
---@param weaponHash string|number
---@param attachments table
---@return boolean
local function UpdateWeaponAttachments(source, weaponHash, attachments)
    local src = source
    if not src or src == 0 then return false end
    if not weaponHash or not attachments then return false end

    local playerWeapons = dbWeapons.GetPlayerWeapons(src)
    if not playerWeapons[weaponHash] then return false end

    playerWeapons[weaponHash].attachments = attachments
    dbWeapons.SavePlayerWeapons(src, playerWeapons)
    TriggerClientEvent('pocus_framework:client:weaponAttachmentsUpdated', src, weaponHash,
        attachments, playerWeapons[weaponHash].ownedAttachments)
    return true
end

---@param source integer
---@param weaponHash string|number
---@param attachmentType string
---@param attachmentHash string|number
---@return boolean
local function PurchaseAttachment(source, weaponHash, attachmentType, attachmentHash)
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

    -- Look up the real price server-side from config
    local attachmentConfig = Config.WeaponAttachments[weaponHash] and Config.WeaponAttachments[weaponHash][attachmentType]
    if not attachmentConfig then return false end

    local price = 0
    for i = 1, #attachmentConfig do
        if attachmentConfig[i].hash == attachmentHash then
            price = attachmentConfig[i].price
            break
        end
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
    TriggerClientEvent('pocus_framework:client:weaponAttachmentsUpdated', src, weaponHash,
        playerWeapons[weaponHash].attachments, playerWeapons[weaponHash].ownedAttachments)
    return true
end

---@param source integer
local function LoadPlayerWeapons(source)
    print('Loading weapons for player:', source)
    local src = source
    if not src or src == 0 then return end

    local playerWeapons = dbWeapons.GetPlayerWeapons(src)
    local ped = GetPlayerPed(src)

    for weaponHash in pairs(playerWeapons) do
        if WeaponData[weaponHash] then
            print('Giving weapon to player:', src, weaponHash)
            GiveWeaponToPed(ped, weaponHash, 255, false, false)
        end
    end

    TriggerClientEvent('pocus_framework:client:receiveWeapons', src, playerWeapons)
end

elib.callback.register('pocus_framework:purchaseWeapon', function(source, weaponHash)
    return PurchaseWeapon(tonumber(source) --[[@as integer]], weaponHash)
end)

elib.callback.register('pocus_framework:updateWeaponAttachments', function(source, weaponHash, attachments)
    return UpdateWeaponAttachments(tonumber(source) --[[@as integer]], weaponHash, attachments)
end)

elib.callback.register('pocus_framework:purchaseAttachment', function(source, weaponHash, attachmentType, attachmentHash)
    return PurchaseAttachment(tonumber(source) --[[@as integer]], weaponHash, attachmentType, attachmentHash)
end)

elib.addCommand('giveweapon', {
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

RegisterNetEvent('pocus_framework:server:playerSpawned', function()
    if GetInvokingResource() then return end
    LoadPlayerWeapons(source)
end)

AddEventHandler('onResourceStart', function(resourceName)
    if GetCurrentResourceName() ~= resourceName then return end

    local players = GetPlayers()
    for i = 1, #players do
        local playerId = tonumber(players[i]) --[[@as integer]]
        if playerId then
            LoadPlayerWeapons(playerId)
        end
    end
end)

return {
    GiveWeapon = GiveWeapon,
    PurchaseWeapon = PurchaseWeapon,
    UpdateWeaponAttachments = UpdateWeaponAttachments,
    PurchaseAttachment = PurchaseAttachment,
    LoadPlayerWeapons = LoadPlayerWeapons,
}
