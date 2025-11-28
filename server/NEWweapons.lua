local dbMoney = lib.require('server.database.money')

local AllowedWeapons = {}
for i = 1, #Config.WeaponShop.weapons do
    AllowedWeapons[#AllowedWeapons + 1] = Config.WeaponShop.weapons[i].hash
end

function GiveWeapon(source, weaponHash)
    if not source or source ~= 0 then return end
    if not weaponHash or not AllowedWeapons[weaponHash] then return end

    local ped = GetPlayerPed(source)
    GiveWeaponToPed(ped, weaponHash, 255, false, false)
end
