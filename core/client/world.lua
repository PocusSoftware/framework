CreateThread(function()
    while true do
        Wait(1200)
        SetPlayerStamina(lib.cache.playerId, 100.0)
    end
end)

CreateThread(function()
    SetRandomEventFlag(false)
    SetDeepOceanScaler(0.0)
    SetPlayerRockstarEditorDisabled(true)
    NetworkSetLocalPlayerSyncLookAt(true)
    local coords = GetEntityCoords(lib.cache.ped)
    RemoveDecalsInRange(coords.x, coords.y, coords.z, 50.0)
end)

local INPUT_VEH_MOUSE_CONTROL_OVERRIDE <const> = 106

-- No mouse steering in modes with `options.noMouseSteering`, GTA's own setting for it has no native.
local startNoMouseSteering = lib.activeLoop(function()
    return lib.cache.vehicle and lib.gamemode.option('noMouseSteering') == true
end, function()
    DisableControlAction(0, INPUT_VEH_MOUSE_CONTROL_OVERRIDE, true)
end)
lib.onCache('vehicle', startNoMouseSteering)
lib.onCache('game', startNoMouseSteering)
startNoMouseSteering()
