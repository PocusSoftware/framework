--- The core settings (recoil, radio animation, time of day) and what they do. How they are
--- shown is up to a settings UI, see lib.settings.

local RADIO_CHECK <const> = 200

---@class RecoilState
---@field enabled boolean
local recoil = {
    enabled = true,
}

---@class RadioAnimationState
---@field animDict string
---@field animName string
---@field isPlaying boolean
local radioAnimation = {
    animDict = 'random@arrests',
    animName = 'generic_radio_chatter',
    isPlaying = false,
}

local TIME_OPTIONS <const> = {
    { label = lib.locale('settings.time_options.dawn'), hour = 6, minute = 0 },
    { label = lib.locale('settings.time_options.morning'), hour = 9, minute = 0 },
    { label = lib.locale('settings.time_options.noon'), hour = 12, minute = 0 },
    { label = lib.locale('settings.time_options.afternoon'), hour = 15, minute = 0 },
    { label = lib.locale('settings.time_options.sunset'), hour = 18, minute = 0 },
    { label = lib.locale('settings.time_options.evening'), hour = 21, minute = 0 },
    { label = lib.locale('settings.time_options.night'), hour = 0, minute = 0 },
    { label = lib.locale('settings.time_options.late_night'), hour = 3, minute = 0 },
}

local currentTime = { hour = 12, minute = 0 }

---@param hour integer
---@param minute integer
local function setTime(hour, minute)
    currentTime.hour = hour
    currentTime.minute = minute
    NetworkOverrideClockTime(hour, minute, 0)
    SetResourceKvp('time_hour', tostring(hour))
    SetResourceKvp('time_minute', tostring(minute))
end

local function stopRadioAnimation()
    radioAnimation.isPlaying = false

    if not IsEntityPlayingAnim(lib.cache.ped, radioAnimation.animDict, radioAnimation.animName, 3) then return end

    StopAnimTask(lib.cache.ped, radioAnimation.animDict, radioAnimation.animName, 1.0)
end

-- Plays the chatter again whenever something cancelled it, only while it is on.
local startRadioLoop = lib.activeLoop(function() return radioAnimation.isPlaying end, function()
    if not IsEntityPlayingAnim(lib.cache.ped, radioAnimation.animDict, radioAnimation.animName, 3) then
        TaskPlayAnim(lib.cache.ped, radioAnimation.animDict, radioAnimation.animName, 8.0, -8.0, -1, 49, 0, false, false, false)
    end
    return RADIO_CHECK
end)

local function playRadioAnimation()
    RequestAnimDict(radioAnimation.animDict)
    while not HasAnimDictLoaded(radioAnimation.animDict) do Wait(0) end
    radioAnimation.isPlaying = true
    TaskPlayAnim(lib.cache.ped, radioAnimation.animDict, radioAnimation.animName, 8.0, -8.0, -1, 49, 0, false, false, false)
    startRadioLoop()
end

--- The radio chatter only belongs to modes with `options.radio`.
---@return boolean
local function inRadioMode()
    return lib.gamemode.option('radio') == true
end

local function toggleRadioAnimation()
    if not inRadioMode() then
        stopRadioAnimation()
        return
    end

    if radioAnimation.isPlaying then
        stopRadioAnimation()
    else
        playRadioAnimation()
    end
end

lib.onCache('game', function()
    if radioAnimation.isPlaying and not inRadioMode() then
        stopRadioAnimation()
    end
end)

local function toggleRecoil()
    recoil.enabled = not recoil.enabled
    lib.emitServer(lib.SERVER_EVENT.RECOIL_TOGGLED, { enabled = recoil.enabled })
end

--- Index of the current time in `TIME_OPTIONS`, 1 when it is none of them.
---@return integer
local function timeIndex()
    for i = 1, #TIME_OPTIONS do
        local option = TIME_OPTIONS[i]
        if option.hour == currentTime.hour and option.minute == currentTime.minute then
            return i
        end
    end
    return 1
end

local TIME_LABELS <const> = {}
for i = 1, #TIME_OPTIONS do
    TIME_LABELS[i] = TIME_OPTIONS[i].label
end

lib.settings.define('recoil', {
    label = lib.locale('settings.recoil.label'),
    kind = 'toggle',
    get = function() return recoil.enabled end,
    set = function(enabled)
        if enabled ~= recoil.enabled then toggleRecoil() end
    end,
})

lib.settings.define('radioAnimation', {
    label = lib.locale('settings.radio_animation.label'),
    kind = 'toggle',
    get = function() return radioAnimation.isPlaying end,
    set = function(playing)
        if playing ~= radioAnimation.isPlaying then toggleRadioAnimation() end
    end,
})

lib.settings.define('time', {
    label = lib.locale('settings.time.label'),
    kind = 'choice',
    choices = TIME_LABELS,
    get = timeIndex,
    set = function(index)
        local option = TIME_OPTIONS[index]
        if option then setTime(option.hour, option.minute) end
    end,
})

lib.addKeybind({
    name = 'radio_animation',
    description = lib.locale('keybinds.radio_animation'),
    defaultKey = 'F',
    onPressed = toggleRadioAnimation,
})

---@return boolean
exports('isRecoilEnabled', function()
    return recoil.enabled
end)

CreateThread(function()
    local savedHour = GetResourceKvpString('time_hour')
    local savedMinute = GetResourceKvpString('time_minute')

    if savedHour and savedMinute then
        currentTime.hour = math.floor(tonumber(savedHour) or 12)
        currentTime.minute = math.floor(tonumber(savedMinute) or 0)
    end

    setTime(currentTime.hour, currentTime.minute)
end)

AddEventHandler('onClientResourceStart', function(resourceName)
    if GetCurrentResourceName() ~= resourceName then return end

    recoil.enabled = true
    stopRadioAnimation()
end)
