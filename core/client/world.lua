lib.tick.add(function()
    SetPlayerStamina(lib.cache.playerId, 100.0)
end, 1200)

SetRandomEventFlag(false)
SetDeepOceanScaler(0.0)
SetPlayerRockstarEditorDisabled(true)
NetworkSetLocalPlayerSyncLookAt(true)
local spawnCoords = GetEntityCoords(lib.cache.ped)
RemoveDecalsInRange(spawnCoords.x, spawnCoords.y, spawnCoords.z, 50.0)

local INPUT_VEH_MOUSE_CONTROL_OVERRIDE <const> = 106

local startNoMouseSteering = lib.activeLoop(function()
    return lib.cache.vehicle and core.gamemode.option('noMouseSteering') == true
end, function()
    DisableControlAction(0, INPUT_VEH_MOUSE_CONTROL_OVERRIDE, true)
end)
lib.onCache('vehicle', startNoMouseSteering)
lib.onCache('game', startNoMouseSteering)
startNoMouseSteering()
