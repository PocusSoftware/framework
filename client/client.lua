AddEventHandler('gameEventTriggered', function(name, args)
    print('game event ' .. name .. ' (' .. json.encode(args) .. ')')
end)

CreateThread(function()
    --[[     StopAudioScenes()
    StartAudioScene('END_CREDITS_SCENE') ]]
    SetRandomEventFlag(false)
    SetDeepOceanScaler(0.0)
    SetPlayerRockstarEditorDisabled(true)
    NetworkSetLocalPlayerSyncLookAt(true)
    local coords = GetEntityCoords(cache.ped)

    RemoveDecalsInRange(coords.x, coords.y, coords.z, .0)
    SetPlayerStamina(cache.playerId, 100.0)
    ReplaceHudColourWithRgba(117, 255, 182, 193, 200) -- Pause menu
    ReplaceHudColourWithRgba(116, 255, 182, 193, 255) -- Pause menu
    ReplaceHudColourWithRgba(142, 255, 182, 193, 255) -- Waypoint
end)
