---@enum EventState
local EVENT_STATE = {
    INACTIVE = 1,
    ACTIVE = 2,
    PAUSED = 3,
}

local STATE_LABELS = {
    [EVENT_STATE.INACTIVE] = elib.locale('events.state_inactive'),
    [EVENT_STATE.ACTIVE] = elib.locale('events.state_active'),
    [EVENT_STATE.PAUSED] = elib.locale('events.state_paused'),
}

local MULTIPLIER <const> = 2.0
local DURATION_MS <const> = 1200000 -- 20 minutes

local eventState = EVENT_STATE.INACTIVE

---@param title string
---@param description string
---@param notifType string
local function notifyAll(title, description, notifType)
    elib.notify(-1, {
        title = title,
        description = description,
        type = notifType,
        duration = 5000,
    })
end


local function stopDoubleEvent()
    eventState = EVENT_STATE.INACTIVE
    print('^1[EVENTS] Double Money/XP Event Ended!^7')
    notifyAll(elib.locale('events.double_ended_title'), elib.locale('events.double_ended'), 'info')
end


local function pauseDoubleEvent()
    eventState = EVENT_STATE.PAUSED
    print('^1[EVENTS] Double Money/XP Event Paused!^7')
    notifyAll(elib.locale('events.double_ended_title'), elib.locale('events.double_ended'), 'info')
end


local function activateDoubleEvent()
    eventState = EVENT_STATE.ACTIVE
    notifyAll(elib.locale('events.double_started_title'), elib.locale('events.double_started'), 'success')
    SetTimeout(DURATION_MS, stopDoubleEvent)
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

---@param source number
local function handleStartCommand(source)
    if eventState == EVENT_STATE.ACTIVE then
        elib.notify(source, { title = elib.locale('events.already_active_title'), description = elib.locale('events.already_active'), type = 'warning' })
        return
    end
    forceStartDoubleEvent()
    elib.notify(source, { title = elib.locale('events.started_title'), description = elib.locale('events.started'), type = 'success' })
end

---@param source number
local function handleStopCommand(source)
    if eventState ~= EVENT_STATE.ACTIVE then
        elib.notify(source, { title = elib.locale('events.none_active_title'), description = elib.locale('events.none_active'), type = 'warning' })
        return
    end
    pauseDoubleEvent()
    elib.notify(source, { title = elib.locale('events.stopped_title'), description = elib.locale('events.stopped'), type = 'success' })
end

---@param source number
local function handleStatusCommand(source)
    elib.notify(source, {
        title = elib.locale('events.status_title'),
        description = elib.locale('events.status', STATE_LABELS[eventState]),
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
