--- The 3-2-1 round start countdown, GTA's COUNTDOWN scaleform.

local ClientConfig = require('addons.ui_native.client.config')
local sounds = require('addons.ui_native.client.sounds')

local LOAD_TIMEOUT <const> = ClientConfig.loadTimeout

---@param from integer
---@param stepMs integer
local function countdown(from, stepMs)
    local scaleform = RequestScaleformMovie('COUNTDOWN')
    local timeout = GetGameTimer() + LOAD_TIMEOUT
    while not HasScaleformMovieLoaded(scaleform) and GetGameTimer() < timeout do
        Wait(0)
    end

    if not HasScaleformMovieLoaded(scaleform) then
        -- Players stay frozen as long as the countdown would have taken.
        Wait(from * stepMs)
        return
    end

    for i = from, 1, -1 do
        PushScaleformMovieFunction(scaleform, 'SET_MESSAGE')
        PushScaleformMovieFunctionParameterInt(i)
        PopScaleformMovieFunctionVoid()
        sounds.play('countdown')

        local stepEnd = GetGameTimer() + stepMs
        while GetGameTimer() < stepEnd do
            DrawScaleformMovieFullscreen(scaleform, 255, 255, 255, 255, 0)
            Wait(0)
        end
    end

    SetScaleformMovieAsNoLongerNeeded(scaleform)
    sounds.play('go')
end

return countdown
