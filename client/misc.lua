CreateThread(function()
    StopAudioScenes()
    StartAudioScene('END_CREDITS_SCENE')
    SetRandomEventFlag(false)
    SetDeepOceanScaler(0.0)
end)

local function ConfigFlags()
    SetPedConfigFlag(cache.ped, DontActivateRagdollFromAnyPedImpact, true)
    SetPedConfigFlag(cache.ped, DisableHelmetArmor, true)
    SetPedResetFlag(cache.ped, 166, 1) -- remove head
    SetPedResetFlag(cache.ped, 95, 1) -- more range for weapon
    SetPlayerRockstarEditorDisabled(true)
end
ConfigFlags()

CreateThread(function()
    local coords = GetEntityCoords(cache.ped)
    local DontActivateRagdollFromAnyPedImpact = 89
    local DisableHelmetArmor = 438
    local stealthKills = {
        'ACT_stealth_kill_a',
        'ACT_stealth_kill_weapon',
        'ACT_stealth_kill_b',
        'ACT_stealth_kill_c',
        'ACT_stealth_kill_d',
        'ACT_stealth_kill_a_gardener',
    }

    RemoveDecalsInRange(coords.x, coords.y, coords.z, 50.0)
    SetPlayerStamina(cache.playerId, 100.0)
    ReplaceHudColourWithRgba(117, 255, 182, 193, 200) -- Pause menu
    ReplaceHudColourWithRgba(116, 255, 182, 193, 255) -- Pause menu
    ReplaceHudColourWithRgba(142, 255, 182, 193, 255) -- Waypoint
    for i = 1, #stealthKills do
        local hash = GetHashKey(stealthKills[i])
        RemoveStealthKill(hash, false)
    end
end)

RegisterCommand('die', function()
    SetEntityHealth(cache.ped, 0)
end, false)

RegisterCommand('fire', function()
    StartEntityFire(cache.ped)
end, false)

lib.onCache('ped', function(ped)
    SetPedCanLosePropsOnDamage(ped, false, 0)
end)

lib.onCache('weapon', function()
    if cache.weapon ~= `WEAPON_UNARMED` and cache.weapon ~= 0 then
        SetPedInfiniteAmmo(cache.ped, true, cache.weapon)
    end
end)
