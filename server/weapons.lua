local dbMoney = require('server.database.money')
local dbWeapons = require('server.database.weapons')
local Config = require('shared.config')
local games = require('server.gamemodes.games')

local WeaponData = {}
for i = 1, #Config.WeaponShop.weapons do
    local weapon = Config.WeaponShop.weapons[i]
    WeaponData[weapon.hash] = weapon
end

---@param source integer
---@param weaponHash string|integer
---@param opts { ammo: integer?, attachments: table? }?
local function GiveWeapon(source, weaponHash, opts)
    local src = source
    if not src or src == 0 then return end
    if not weaponHash or not WeaponData[weaponHash] then return end

    opts = opts or {}
    local ammo = opts.ammo
    local attachments = opts.attachments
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
            title = lib.locale('weapon_shop.title'),
            description = lib.locale('weapon_shop.already_owned'),
            type = 'error',
        })
        return false
    end

    local currentMoney = dbMoney.GetPlayerMoney(src)
    if not currentMoney then return false end

    if currentMoney < weaponInfo.price then
        lib.notify(src, {
            title = lib.locale('weapon_shop.title'),
            description = lib.locale('weapon_shop.not_enough_money'),
            type = 'error',
        })
        return false
    end

    dbMoney.RemovePlayerMoney(src, weaponInfo.price)
    GiveWeapon(src, weaponHash)
    lib.notify(src, {
        title = lib.locale('weapon_shop.title'),
        description = lib.locale('weapon_shop.purchased', weaponInfo.label, weaponInfo.price),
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
    local weaponEntry = playerWeapons[weaponHash]
    if not weaponEntry then return false end

    local ownedAttachments = weaponEntry.ownedAttachments or {}
    for attachmentType, attachmentHash in pairs(attachments) do
        if attachmentHash ~= -1 then
            local owned = ownedAttachments[attachmentType]
            if not owned or not owned[tostring(attachmentHash)] then
                return false
            end
        end
    end

    weaponEntry.attachments = attachments
    dbWeapons.SavePlayerWeapons(src, playerWeapons)
    TriggerClientEvent('pocus_framework:client:weaponAttachmentsUpdated', src, weaponHash,
        weaponEntry.attachments, weaponEntry.ownedAttachments)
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
            title = lib.locale('weapon_attachments.notify_title'),
            description = lib.locale('weapon_attachments.not_enough_money'),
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

lib.callback.register('pocus_framework:purchaseWeapon', function(source, weaponHash)
    return PurchaseWeapon(source, weaponHash)
end)

lib.callback.register('pocus_framework:updateWeaponAttachments', function(source, weaponHash, attachments)
    return UpdateWeaponAttachments(source, weaponHash, attachments)
end)

lib.callback.register('pocus_framework:purchaseAttachment', function(source, weaponHash, attachmentType, attachmentHash)
    return PurchaseAttachment(source, weaponHash, attachmentType, attachmentHash)
end)

lib.addCommand('giveweapon', {
    help = lib.locale('commands.giveweapon.help'),
    params = {
        {
            name = 'target',
            type = 'playerId',
            help = lib.locale('commands.giveweapon.target_help'),
        },
        {
            name = 'weapon',
            type = 'string',
            help = lib.locale('commands.giveweapon.weapon_help'),
        },
    },
    restricted = true,
}, function(_, args)
    local target = args.target
    local weapon = args.weapon
    if not target or not weapon then return end

    GiveWeapon(target, weapon)
end)

RegisterNetEvent('pocus_framework:server:playerSpawned', function()
    if GetInvokingResource() then return end
    local src = source
    if games.getFromPlayer(src) then return end
    LoadPlayerWeapons(src)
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
