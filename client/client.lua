--[[
CreateThread(function()
    while true do
        Wait(1000)
        SetPlayerStamina(PlayerId(), 100.0)
    end
end)
]]

CreateThread(function()
    while true do
        Wait(1000)
        local currentStamina = GetPlayerSprintStaminaRemaining(cache.playerId) / 100.0
        if not currentStamina < 0.8 then return end
        RestorePlayerStamina(cache.playerId, currentStamina + 0.2)
    end
end)

CreateThread(function()
    SetRandomEventFlag(false)
    SetDeepOceanScaler(0.0)
    SetPlayerRockstarEditorDisabled(true)
    NetworkSetLocalPlayerSyncLookAt(true)
    local coords = GetEntityCoords(cache.ped)

    RemoveDecalsInRange(coords.x, coords.y, coords.z, 50.0)
    ReplaceHudColourWithRgba(117, 255, 182, 193, 200) -- Pause menu
    ReplaceHudColourWithRgba(116, 255, 182, 193, 255) -- Pause menu
    ReplaceHudColourWithRgba(142, 255, 182, 193, 255) -- Waypoint
end)
