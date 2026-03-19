local HUD_COLOR_INDEX = {
    pauseMenu1 = 116,
    pauseMenu2 = 117,
    waypoint = 142,
}

CreateThread(function()
    while true do
        Wait(1200)
        SetPlayerStamina(elib.cache.playerId, 100.0)
    end
end)

CreateThread(function()
    SetRandomEventFlag(false)
    SetDeepOceanScaler(0.0)
    SetPlayerRockstarEditorDisabled(true)
    NetworkSetLocalPlayerSyncLookAt(true)
    local coords = GetEntityCoords(elib.cache.ped)

    RemoveDecalsInRange(coords.x, coords.y, coords.z, 50.0)
    ReplaceHudColourWithRgba(HUD_COLOR_INDEX.pauseMenu1, 255, 182, 193, 200)
    ReplaceHudColourWithRgba(HUD_COLOR_INDEX.pauseMenu2, 255, 182, 193, 255)
    ReplaceHudColourWithRgba(HUD_COLOR_INDEX.waypoint, 255, 182, 193, 255)
end)
