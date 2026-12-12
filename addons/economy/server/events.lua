local config = require('addons.economy.config.server')

---@enum EventState
local EVENT_STATE <const> = {
    INACTIVE = 1,
    ACTIVE = 2,
    PAUSED = 3,
}

local STATE_LABELS <const> = {
    [EVENT_STATE.INACTIVE] = lib.locale('events.state_inactive'),
    [EVENT_STATE.ACTIVE] = lib.locale('events.state_active'),
    [EVENT_STATE.PAUSED] = lib.locale('events.state_paused'),
}

local MULTIPLIER <const> = config.Events.multiplier
local DURATION_MS <const> = config.Events.duration * 60000

local eventState = EVENT_STATE.INACTIVE
local activation = 0

---@param title string
---@param description string
---@param notifType string
local function notifyAll(title, description, notifType)
    lib.notify(-1, {
        title = title,
        description = description,
        type = notifType,
        duration = 5000,
    })
end

local function stopDoubleEvent()
    eventState = EVENT_STATE.INACTIVE
    print('^1[EVENTS] Double Money/XP Event Ended!^7')
    notifyAll(lib.locale('events.double_ended_title'), lib.locale('events.double_ended'), 'info')
end

local function pauseDoubleEvent()
    eventState = EVENT_STATE.PAUSED
    print('^1[EVENTS] Double Money/XP Event Paused!^7')
    notifyAll(lib.locale('events.double_ended_title'), lib.locale('events.double_ended'), 'info')
end

local function activateDoubleEvent()
    eventState = EVENT_STATE.ACTIVE
    notifyAll(lib.locale('events.double_started_title'), lib.locale('events.double_started'), 'success')
    activation += 1
    local current = activation
    SetTimeout(DURATION_MS, function()
        if activation == current and eventState ~= EVENT_STATE.INACTIVE then
            stopDoubleEvent()
        end
    end)
end

local function startDoubleEvent()
    if eventState ~= EVENT_STATE.INACTIVE then return end
    activateDoubleEvent()
end

local function forceStartDoubleEvent()
    if eventState == EVENT_STATE.ACTIVE then return end
    activateDoubleEvent()
end

---@return number
local function getMoneyMultiplier()
    return eventState == EVENT_STATE.ACTIVE and MULTIPLIER or 1.0
end

---@return number
local function getXPMultiplier()
    return eventState == EVENT_STATE.ACTIVE and MULTIPLIER or 1.0
end

---@param source integer
local function handleStartCommand(source)
    if eventState == EVENT_STATE.ACTIVE then
        lib.notify(source, { title = lib.locale('events.already_active_title'), description = lib.locale('events.already_active'), type = 'warning' })
        return
    end
    forceStartDoubleEvent()
    lib.notify(source, { title = lib.locale('events.started_title'), description = lib.locale('events.started'), type = 'success' })
end

---@param source integer
local function handleStopCommand(source)
    if eventState ~= EVENT_STATE.ACTIVE then
        lib.notify(source, { title = lib.locale('events.none_active_title'), description = lib.locale('events.none_active'), type = 'warning' })
        return
    end
    pauseDoubleEvent()
    lib.notify(source, { title = lib.locale('events.stopped_title'), description = lib.locale('events.stopped'), type = 'success' })
end

---@param source integer
local function handleStatusCommand(source)
    lib.notify(source, {
        title = lib.locale('events.status_title'),
        description = lib.locale('events.status', STATE_LABELS[eventState]),
        type = 'info',
    })
end

return {
    getMoneyMultiplier = getMoneyMultiplier,
    getXPMultiplier = getXPMultiplier,
    startDoubleEvent = startDoubleEvent,
    forceStartDoubleEvent = forceStartDoubleEvent,
    stopDoubleEvent = stopDoubleEvent,
    pauseDoubleEvent = pauseDoubleEvent,
    handleStartCommand = handleStartCommand,
    handleStopCommand = handleStopCommand,
    handleStatusCommand = handleStatusCommand,
}
