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

CreateThread(function()
    SetPlayerRockstarEditorDisabled(true)
    NetworkSetLocalPlayerSyncLookAt(true)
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

lib.onCache('weapon', function()
    if cache.weapon ~= `WEAPON_UNARMED` and cache.weapon ~= 0 then
        SetPedInfiniteAmmo(cache.ped, true, cache.weapon)
    end
end)
