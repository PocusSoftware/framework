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
end)
