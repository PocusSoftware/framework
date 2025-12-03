local dbMoney = lib.require('server.database.money')
local dbWeapons = lib.require('server.database.weapons')

local AllowedWeapons = {}
for i = 1, #Config.WeaponShop.weapons do
    AllowedWeapons[#AllowedWeapons + 1] = Config.WeaponShop.weapons[i].hash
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
end

local function PurchaseWeapon(source, weaponHash)
    local src = source
    if not src or src == 0 then return end
    if not weaponHash or not AllowedWeapons[weaponHash] then return false end

    local currentMoney = dbMoney.GetPlayerMoney(src)
    if not currentMoney then return false end

    if currentMoney < Config.WeaponShop.weapons[weaponHash].price then
        lib.notify(src, {
            title = 'Weapon Shop',
            description = 'Not enough money',
            type = 'error',
        })
        return false
    end

    dbMoney.RemovePlayerMoney(src, Config.WeaponShop.weapons[weaponHash].price)
    GiveWeapon(src, weaponHash)
    lib.notify(src, {
        title = 'Weapon Shop',
        description = ('Purchased %s for $%s'):format(
            Config.WeaponShop.weapons[weaponHash].label,
            Config.WeaponShop.weapons[weaponHash].price),
        type = 'success',
    })
    return true
end

local function PurchaseAttachments(source, weaponHash, attachments)
    local src = source
    if not src or src == 0 then return end
    if not weaponHash or not AllowedWeapons[weaponHash] then return false end
    if not attachments or type(attachments) ~= 'table' then return false end

    local totalPrice = 0
    for i = 1, #attachments do
        local attachment = Config.WeaponShop.attachments[weaponHash] and
          Config.WeaponShop.attachments[weaponHash][attachments[i]]
        if attachment then
            totalPrice = totalPrice + attachment.price
        else
            return false
        end
    end

    local currentMoney = dbMoney.GetPlayerMoney(src)
    if not currentMoney then return false end

    if currentMoney < totalPrice then
        lib.notify(src, {
            title = 'Weapon Shop',
            description = 'Not enough money for attachments',
            type = 'error',
        })
        return false
    end

    dbMoney.RemovePlayerMoney(src, totalPrice)
    dbWeapons.GiveWeaponAttachments(src, weaponHash, attachments)

    lib.notify(src, {
        title = 'Weapon Shop',
        description = 'Purchased attachments successfully',
        type = 'success',
    })
    return true
end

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
    PurchaseAttachments = PurchaseAttachments,
}
