local dbMoney = lib.require('server.database.money')
local dbWeapons = lib.require('server.database.weapons')

local AllowedWeapons = {}
for i = 1, #Config.WeaponShop.weapons do
    AllowedWeapons[#AllowedWeapons + 1] = Config.WeaponShop.weapons[i].hash
end

local function GiveWeapon(source, weaponHash)
    if not source or source == 0 then return end
    if not weaponHash or not AllowedWeapons[weaponHash] then return end

    local playerWeapons = dbWeapons.GetPlayerWeapons(source)
    if playerWeapons[weaponHash] then return end

    local ped = GetPlayerPed(source)
    GiveWeaponToPed(ped, weaponHash, 255, false, false)
end

function PurchaseWeapon(source, weaponHash)
    if not source or source == 0 then return end
    if not weaponHash or not AllowedWeapons[weaponHash] then return false end

    local currentMoney = dbMoney.GetPlayerMoney(source)
    if not currentMoney then return false end

    if currentMoney < Config.WeaponShop.weapons[weaponHash].price then
        lib.notify(source, {
            title = 'Weapon Shop',
            description = 'Not enough money',
            type = 'error',
        })
        return false
    end

    dbMoney.RemovePlayerMoney(source, Config.WeaponShop.weapons[weaponHash].price)
    GiveWeapon(source, weaponHash)

    lib.notify(source, {
        title = 'Weapon Shop',
        description = ('Purchased %s for $%s'):format(
            Config.WeaponShop.weapons[weaponHash].label,
            Config.WeaponShop.weapons[weaponHash].price),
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
