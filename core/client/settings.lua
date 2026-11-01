local ui = lib.ui
local ClientConfig = require('core.client.config')

local PLAYLIST <const> = ClientConfig.Music.playlist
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
    { label = 'Dawn (6:00)', hour = 6, minute = 0 },
    { label = 'Morning (9:00)', hour = 9, minute = 0 },
    { label = 'Noon (12:00)', hour = 12, minute = 0 },
    { label = 'Afternoon (15:00)', hour = 15, minute = 0 },
    { label = 'Sunset (18:00)', hour = 18, minute = 0 },
    { label = 'Evening (21:00)', hour = 21, minute = 0 },
    { label = 'Night (0:00)', hour = 0, minute = 0 },
    { label = 'Late Night (3:00)', hour = 3, minute = 0 },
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

--- The radio chatter only belongs to FFA games.
---@return boolean
local function inFFA()
    return lib.cache.game?.group == 'ffa'
end

local function toggleRadioAnimation()
    if not inFFA() then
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
    if radioAnimation.isPlaying and not inFFA() then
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

---@param on boolean
---@return string
local function onOff(on)
    return lib.locale(on and 'settings.on' or 'settings.off')
end

---@type MenuOptions
local SETTINGS_MENU <const> = {
    title = lib.locale('settings.title'),
    rows = {
        {
            label = lib.locale('settings.recoil.label'),
            value = function() return onOff(recoil.enabled) end,
            change = toggleRecoil,
            select = toggleRecoil,
        },
        {
            label = lib.locale('settings.radio_animation.label'),
            value = function() return onOff(radioAnimation.isPlaying) end,
            change = toggleRadioAnimation,
            select = toggleRadioAnimation,
        },
        {
            label = lib.locale('settings.music.label'),
            value = function() return onOff(lib.cache.music == true) end,
            change = function() lib.cache.set('music', not lib.cache.music) end,
            select = function() lib.cache.set('music', not lib.cache.music) end,
        },
        {
            label = lib.locale('settings.song.label'),
            value = function() return PLAYLIST[lib.cache.musicSong or 1].label end,
            change = function(step)
                lib.cache.set('musicSong', ((lib.cache.musicSong or 1) - 1 + step) % #PLAYLIST + 1)
            end,
        },
        {
            label = lib.locale('settings.time.label'),
            value = function() return TIME_OPTIONS[timeIndex()].label end,
            change = function(step)
                local option = TIME_OPTIONS[(timeIndex() - 1 + step) % #TIME_OPTIONS + 1]
                setTime(option.hour, option.minute)
            end,
        },
        {
            label = lib.locale('settings.close'),
            select = function() ui.closeMenu() end,
        },
    },
}

--- F3 opens the settings, pressing it again closes them.
local function toggleMenu()
    if ui.isMenuOpen() then
        ui.closeMenu()
    else
        ui.openMenu(SETTINGS_MENU)
    end
end

lib.addKeybind({
    name = 'radio_animation',
    description = lib.locale('keybinds.radio_animation'),
    defaultKey = 'F',
    onPressed = toggleRadioAnimation,
})

lib.addKeybind({
    name = 'open_settings',
    description = lib.locale('keybinds.open_settings'),
    defaultKey = 'F3',
    onPressed = toggleMenu,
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
