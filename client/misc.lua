local PED_FLAG = {
    DIES_INSTANTLY_WHEN_SWIMMING = 5,
    FORCE_DIE_IN_CAR = 28,
    DONT_ACTIVATE_RAGDOLL_FROM_ANY_PED_IMPACT = 89,
    DONT_ACTIVATE_RAGDOLL_FROM_ELECTROCUTION = 110,
    DISABLE_BLOOD_POOL_CREATION = 153,
    CAN_LOSE_PROPS_ON_DAMAGE = 228,
    DISABLE_HELMET_ARMOR = 438,
    IGNORE_BEING_ON_FIRE = 430,
    PED_FLAG_BLOCK_ELECTRIC_WEAPON_DAMAGE = 461,
}
local stealthKills = {
    `ACT_stealth_kill_a`,
    `ACT_stealth_kill_weapon`,
    `ACT_stealth_kill_b`,
    `ACT_stealth_kill_c`,
    `ACT_stealth_kill_d`,
    `ACT_stealth_kill_a_gardener`,
}

CreateThread(function()
    StopAudioScenes()
    StartAudioScene('END_CREDITS_SCENE')
    SetRandomEventFlag(false)
    SetDeepOceanScaler(0.0)
end)

lib.onCache('ped', function()
    SetPedConfigFlag(cache.ped, PED_FLAG.CAN_LOSE_PROPS_ON_DAMAGE, false)
    for i = 1, #PED_FLAG do
        local flag = PED_FLAG[i]
        SetPedConfigFlag(cache.ped, flag, true)
    end
end)

CreateThread(function()
    SetPlayerRockstarEditorDisabled(true)
    local coords = GetEntityCoords(cache.ped)

    RemoveDecalsInRange(coords.x, coords.y, coords.z, 50.0)
    SetPlayerStamina(cache.playerId, 100.0)
    ReplaceHudColourWithRgba(117, 255, 182, 193, 200) -- Pause menu
    ReplaceHudColourWithRgba(116, 255, 182, 193, 255) -- Pause menu
    ReplaceHudColourWithRgba(142, 255, 182, 193, 255) -- Waypoint

    for i = 1, #stealthKills do
        local hash = stealthKills[i]
        RemoveStealthKill(hash, false)
    end
end)

RegisterCommand('die', function()
    SetEntityHealth(cache.ped, 0)
end, false)

RegisterCommand('fire', function()
    StartEntityFire(cache.ped)
end, false)

lib.onCache('weapon', function()
    if cache.weapon ~= `WEAPON_UNARMED` and cache.weapon ~= 0 then
        SetPedInfiniteAmmo(cache.ped, true, cache.weapon)
    end
end)
