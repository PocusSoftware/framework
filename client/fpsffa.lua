local FIRST_PERSON_VIEW_MODE <const> = 4
local IDLE_WAIT <const> = 500

local locked = false

lib.onClient(lib.CLIENT_EVENT.FIRST_PERSON_LOCKED, function()
    locked = true
end)

lib.onClient(lib.CLIENT_EVENT.FIRST_PERSON_UNLOCKED, function()
    locked = false
end)

CreateThread(function()
    while true do
        if locked then
            SetFollowPedCamViewMode(FIRST_PERSON_VIEW_MODE)
            Wait(0)
        else
            Wait(IDLE_WAIT)
        end
    end
end)
