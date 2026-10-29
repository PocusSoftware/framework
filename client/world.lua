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
local IDLE_WAIT <const> = 500

-- No mouse steering in any car, GTA's own setting for it has no native.
CreateThread(function()
    while true do
        if IsPedInAnyVehicle(lib.cache.ped, false) then
            DisableControlAction(0, INPUT_VEH_MOUSE_CONTROL_OVERRIDE, true)
            Wait(0)
        else
            Wait(IDLE_WAIT)
        end
    end
end)
