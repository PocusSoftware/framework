---@param weaponHash string
local function upgradeWeapon(weaponHash)
    local ped = PlayerPedId()
    RemoveAllPedWeapons(ped, false)
    GiveWeaponToPed(ped, math.floor(joaat(weaponHash)), 255, false, true)
end

lib.onClient(lib.CLIENT_EVENT.GUN_GAME_WEAPON_UPGRADED, function(payload)
    upgradeWeapon(payload.weaponHash)
end)
