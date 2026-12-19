---@param weaponHash integer?
local function applyAmmo(weaponHash)
    if not weaponHash or weaponHash == `WEAPON_UNARMED` or weaponHash == 0 then return end
    SetPedInfiniteAmmo(lib.cache.ped, core.gamemode.option('infiniteAmmo') ~= false, weaponHash)
end

lib.onCache('weapon', applyAmmo)
lib.onCache('game', function(game, previous)
    if game?.mode ~= previous?.mode then applyAmmo(lib.cache.weapon) end
end)

local stealthKills = {
    `ACT_stealth_kill_a`,
    `ACT_stealth_kill_weapon`,
    `ACT_stealth_kill_b`,
    `ACT_stealth_kill_c`,
    `ACT_stealth_kill_d`,
    `ACT_stealth_kill_a_gardener`,
}
for i = 1, #stealthKills do
    RemoveStealthKill(stealthKills[i], false)
end
