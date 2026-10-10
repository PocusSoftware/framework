---@param weaponHash string
local function upgradeWeapon(weaponHash)
    local ped = PlayerPedId()
    RemoveAllPedWeapons(ped, false)
    GiveWeaponToPed(ped, math.floor(joaat(weaponHash)), 255, false, true)
end

RegisterNetEvent('pocus_framework:client:gunGameWeaponUpgraded', upgradeWeapon)
