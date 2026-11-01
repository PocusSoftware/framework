--- Weapon behaviour every mode shares: infinite ammo, no stealth kills.

lib.onCache('weapon', function(weaponHash)
    if not weaponHash or weaponHash == `WEAPON_UNARMED` or weaponHash == 0 then return end
    SetPedInfiniteAmmo(lib.cache.ped, true, weaponHash)
end)

local stealthKills = {
    `ACT_stealth_kill_a`,
    `ACT_stealth_kill_weapon`,
    `ACT_stealth_kill_b`,
    `ACT_stealth_kill_c`,
    `ACT_stealth_kill_d`,
    `ACT_stealth_kill_a_gardener`,
}
CreateThread(function()
    for i = 1, #stealthKills do
        local hash = stealthKills[i]
        RemoveStealthKill(hash, false)
    end
end)
