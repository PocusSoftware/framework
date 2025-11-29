local dbMoney = lib.require('server.database.money')

local AllowedWeapons = {}
for i = 1, #Config.WeaponShop.weapons do
    AllowedWeapons[#AllowedWeapons + 1] = Config.WeaponShop.weapons[i].hash
end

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

function GiveWeapon(source, weaponHash)
    if not source or source ~= 0 then return end
    if not weaponHash or not AllowedWeapons[weaponHash] then return end

    local ped = GetPlayerPed(source)
    GiveWeaponToPed(ped, weaponHash, 255, false, false)
end
