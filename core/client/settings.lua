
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

---@type {label:string, hour:integer, minute:integer}[]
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

local preferredHour = math.floor(tonumber(GetResourceKvpString('time_hour')) or 12)
local preferredMinute = math.floor(tonumber(GetResourceKvpString('time_minute')) or 0)
---@type integer?, integer?
local appliedHour, appliedMinute

local function timeAvailable()
    local option = core.gamemode.option('time')
    return option == nil or option == true
end

local function applyTime()
    local option = core.gamemode.option('time')
    ---@type integer?, integer?
    local hour, minute = preferredHour, preferredMinute
    if type(option) == 'number' then
        hour, minute = math.tointeger(option), 0
    elseif type(option) == 'table' then
        hour, minute = math.tointeger(option.hour), math.tointeger(option.minute or 0)
    end

    if not hour or hour < 0 or hour > 23
    or not minute or minute < 0 or minute > 59 then
        hour, minute = 12, 0
    end
    if hour == appliedHour and minute == appliedMinute then return end
    NetworkOverrideClockTime(hour, minute, 0)
    appliedHour, appliedMinute = hour, minute
end

local function stopRadioAnimation()
    radioAnimation.isPlaying = false

    if not IsEntityPlayingAnim(lib.cache.ped, radioAnimation.animDict, radioAnimation.animName, 3) then return end

    StopAnimTask(lib.cache.ped, radioAnimation.animDict, radioAnimation.animName, 1.0)
end

local startRadioLoop = lib.activeLoop(function() return radioAnimation.isPlaying end, function()
    if not IsEntityPlayingAnim(lib.cache.ped, radioAnimation.animDict, radioAnimation.animName, 3) then
        TaskPlayAnim(lib.cache.ped, radioAnimation.animDict, radioAnimation.animName, 8.0, -8.0, -1, 49, 0, false, false, false)
    end
    return RADIO_CHECK
end)

---@return boolean
local function inRadioMode()
    return lib.cache.game ~= nil and core.gamemode.isFeatureAllowed('radioAnimation')
end

local function playRadioAnimation()
    RequestAnimDict(radioAnimation.animDict)
    while not HasAnimDictLoaded(radioAnimation.animDict) do Wait(0) end
    if not inRadioMode() then return end
    radioAnimation.isPlaying = true
    TaskPlayAnim(lib.cache.ped, radioAnimation.animDict, radioAnimation.animName, 8.0, -8.0, -1, 49, 0, false, false, false)
    startRadioLoop()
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

---@return integer
local function timeIndex()
    for i = 1, #TIME_OPTIONS do
        local option = TIME_OPTIONS[i]
        if option.hour == preferredHour and option.minute == preferredMinute then
            return i
        end
    end
    return 1
end

---@type string[]
local TIME_LABELS <const> = {}
for i = 1, #TIME_OPTIONS do
    TIME_LABELS[i] = TIME_OPTIONS[i].label
end

core.settings.define('recoil', {
    label = lib.locale('settings.recoil.label'),
    kind = 'toggle',
    get = function() return recoil.enabled end,
    set = function(enabled)
        if enabled ~= recoil.enabled then toggleRecoil() end
    end,
})

core.settings.define('radioAnimation', {
    label = lib.locale('settings.radio_animation.label'),
    kind = 'toggle',
    get = function() return radioAnimation.isPlaying end,
    set = function(playing)
        if playing ~= radioAnimation.isPlaying then toggleRadioAnimation() end
    end,
})

core.settings.define('time', {
    label = lib.locale('settings.time.label'),
    kind = 'choice',
    choices = TIME_LABELS,
    available = timeAvailable,
    get = timeIndex,
    set = function(index)
        local option = TIME_OPTIONS[index]
        if not option or not timeAvailable() then return end
        preferredHour, preferredMinute = option.hour, option.minute
        SetResourceKvp('time_hour', tostring(preferredHour))
        SetResourceKvp('time_minute', tostring(preferredMinute))
        applyTime()
    end,
})

local WEATHER_TYPES <const> = {
    'CLEAR', 'EXTRASUNNY', 'CLOUDS', 'OVERCAST', 'FOGGY', 'SMOG', 'RAIN', 'THUNDER',
    'CLEARING', 'NEUTRAL', 'SNOW', 'SNOWLIGHT', 'BLIZZARD', 'XMAS', 'HALLOWEEN',
}
---@type string[], table<string, integer>
local weatherLabels, weatherIndices = {}, {}
for index, name in ipairs(WEATHER_TYPES) do
    weatherLabels[index] = lib.locale('settings.weather_options.' .. name:lower())
    weatherIndices[name] = index
end

local preferredWeather = weatherIndices[GetResourceKvpString('weather')] or 1
---@type integer?
local appliedWeather

local function modeWeather()
    local option = core.gamemode.option('weather')
    if option == nil then return nil end
    return type(option) == 'string' and weatherIndices[option:upper()] or 1
end

local function applyWeather()
    local index = modeWeather() or preferredWeather
    if appliedWeather == index then return end
    SetOverrideWeather(WEATHER_TYPES[index])
    appliedWeather = index
end

core.settings.define('weather', {
    label = lib.locale('settings.weather.label'),
    kind = 'choice',
    choices = weatherLabels,
    available = function() return modeWeather() == nil end,
    get = function() return preferredWeather end,
    set = function(index)
        if type(index) ~= 'number' or not WEATHER_TYPES[index] or modeWeather() then return end
        preferredWeather = index
        SetResourceKvp('weather', WEATHER_TYPES[index])
        applyWeather()
    end,
})

lib.onCache('game', applyTime)
applyTime()
lib.onCache('game', applyWeather)
applyWeather()

AddEventHandler('onResourceStop', function(resource)
    if resource == lib.cache.resource then ClearOverrideWeather() end
end)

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

AddEventHandler('onClientResourceStart', function(resourceName)
    if resourceName ~= lib.cache.resource then return end

    recoil.enabled = true
    stopRadioAnimation()
end)
