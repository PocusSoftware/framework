CreateThread(function()
    StopAudioScenes()
    StartAudioScene('END_CREDITS_SCENE')
    SetRandomEventFlag(false)
    SetDeepOceanScaler(0.0)
    SetPlayerRockstarEditorDisabled(true)
end)

CreateThread(function()
    local coords = GetEntityCoords(cache.ped)
    RemoveDecalsInRange(coords.x, coords.y, coords.z, 50.0)
    SetPlayerStamina(cache.playerId, 100.0)
    ReplaceHudColourWithRgba(117, 255, 182, 193, 200) -- Pause menu
    ReplaceHudColourWithRgba(116, 255, 182, 193, 255) -- Pause menu
    ReplaceHudColourWithRgba(142, 255, 182, 193, 255) -- Waypoint
end)

RegisterCommand('die', function()
    SetEntityHealth(cache.ped, 0)
end, false)

RegisterCommand('fire', function()
    StartEntityFire(PlayerPedId())
end, false)

lib.onCache('ped', function(ped)
    SetPedCanLosePropsOnDamage(ped, false, 0)
end)

lib.onCache('weapon', function()
    if cache.weapon ~= `WEAPON_UNARMED` and cache.weapon ~= 0 then
        SetPedInfiniteAmmo(cache.ped, true, cache.weapon)
    end
end)
