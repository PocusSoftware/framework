
local ClientConfig = require('addons.ui_native.config.client')
local sounds = require('addons.ui_native.client.sounds')

local LOAD_TIMEOUT <const> = ClientConfig.loadTimeout

---@param from integer
---@param stepMs integer
---@param cancelled? fun(): boolean
local function countdown(from, stepMs, cancelled)
    local scaleform = RequestScaleformMovie('COUNTDOWN')
    local timeout = GetGameTimer() + LOAD_TIMEOUT
    while not HasScaleformMovieLoaded(scaleform) and GetGameTimer() < timeout do
        Wait(0)
    end

    if not HasScaleformMovieLoaded(scaleform) then
        local endsAt = GetGameTimer() + from * stepMs
        while GetGameTimer() < endsAt and not (cancelled and cancelled()) do
            Wait(0)
        end
        return
    end

    for i = from, 1, -1 do
        PushScaleformMovieFunction(scaleform, 'SET_MESSAGE')
        PushScaleformMovieFunctionParameterInt(i)
        PopScaleformMovieFunctionVoid()
        sounds.play('countdown')

        local stepEnd = GetGameTimer() + stepMs
        while GetGameTimer() < stepEnd do
            if cancelled and cancelled() then
                SetScaleformMovieAsNoLongerNeeded(scaleform)
                return
            end
            DrawScaleformMovieFullscreen(scaleform, 255, 255, 255, 255, 0)
            Wait(0)
        end
    end

    SetScaleformMovieAsNoLongerNeeded(scaleform)
    sounds.play('go')
end

return countdown
