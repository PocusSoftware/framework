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

local TIME_OPTIONS = {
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

local openMenu

local function openTimeMenu()
    local options = {}
    for i = 1, #TIME_OPTIONS do
        local opt = TIME_OPTIONS[i]
        local isCurrent = currentTime.hour == opt.hour and currentTime.minute == opt.minute
        options[i] = {
            title = opt.label,
            description = isCurrent and elib.locale('settings.time.currently_selected') or nil,
            icon = isCurrent and 'fas fa-check' or 'fas fa-clock',
            onSelect = function()
                setTime(opt.hour, opt.minute)
                openTimeMenu()
            end,
        }
    end

    lib.registerContext({
        id = 'time_selection_menu',
        title = elib.locale('settings.time.menu_title'),
        menu = 'settings_menu',
        options = options,
    })
    lib.showContext('time_selection_menu')
end

local function stopRadioAnimation()
    radioAnimation.isPlaying = false

    if not IsEntityPlayingAnim(elib.cache.ped, radioAnimation.animDict, radioAnimation.animName, 3) then return end

    StopAnimTask(elib.cache.ped, radioAnimation.animDict, radioAnimation.animName, 1.0)
end

local function playRadioAnimation()
    RequestAnimDict(radioAnimation.animDict)
    while not HasAnimDictLoaded(radioAnimation.animDict) do Wait(0) end
    radioAnimation.isPlaying = true
    TaskPlayAnim(elib.cache.ped, radioAnimation.animDict, radioAnimation.animName, 8.0, -8.0, -1, 49, 0, false, false, false)
end

local function toggleRadioAnimation()
    if radioAnimation.isPlaying then
        stopRadioAnimation()
    else
        playRadioAnimation()
    end
end

CreateThread(function()
    while true do
        if radioAnimation.isPlaying then
            if not IsEntityPlayingAnim(elib.cache.ped, radioAnimation.animDict, radioAnimation.animName, 3) then
                TaskPlayAnim(elib.cache.ped, radioAnimation.animDict, radioAnimation.animName, 8.0, -8.0, -1, 49, 0, false, false, false)
            end
            Wait(200)
        else
            Wait(500)
        end
    end
end)

local function toggleRecoil()
    recoil.enabled = not recoil.enabled
    TriggerServerEvent('pocus_framework:server:recoilToggled', recoil.enabled)
    elib.notify({
        title = elib.locale('settings.recoil.label'),
        description = recoil.enabled and elib.locale('settings.recoil.enabled') or elib.locale('settings.recoil.disabled'),
        type = 'success',
    })
end

openMenu = function()
    lib.registerContext({
        id = 'settings_menu',
        title = elib.locale('settings.title'),
        options = {
            {
                title = elib.locale('settings.recoil.label'),
                description = recoil.enabled and elib.locale('settings.recoil.enabled') or elib.locale('settings.recoil.disabled'),
                icon = 'fas fa-gun',
                onSelect = function()
                    toggleRecoil()
                    Wait(100)
                    openMenu()
                end,
            },
            {
                title = elib.locale('settings.radio_animation.label'),
                description = radioAnimation.isPlaying and elib.locale('settings.radio_animation.playing') or elib.locale('settings.radio_animation.stopped'),
                icon = 'fas fa-music',
                onSelect = function()
                    toggleRadioAnimation()
                    Wait(100)
                    openMenu()
                end,
            },
            {
                title = elib.locale('settings.time.label'),
                description = elib.locale('settings.time.current', currentTime.hour, currentTime.minute),
                icon = 'fas fa-clock',
                onSelect = openTimeMenu,
            },
        },
    })

    lib.showContext('settings_menu')
end

elib.addKeybind({
    name = 'radio_animation',
    description = elib.locale('keybinds.radio_animation'),
    defaultKey = 'F',
    onPressed = toggleRadioAnimation,
})

elib.addKeybind({
    name = 'open_settings',
    description = elib.locale('keybinds.open_settings'),
    defaultKey = 'F3',
    onPressed = openMenu,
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
