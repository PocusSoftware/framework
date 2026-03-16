---@enum EventState
local EVENT_STATE = {
    INACTIVE = 1,
    ACTIVE = 2,
    PAUSED = 3,
}

local STATE_LABELS = {
    [EVENT_STATE.INACTIVE] = 'Inactive',
    [EVENT_STATE.ACTIVE] = 'Active',
    [EVENT_STATE.PAUSED] = 'Paused',
}

local MULTIPLIER = 2.0
local DURATION_MS = 1200000 -- 20 minutes

local eventState = EVENT_STATE.INACTIVE

---@param title string
---@param description string
---@param notifType string
local function notifyAll(title, description, notifType)
    TriggerClientEvent('ox_lib:notify', -1, {
        title = title,
        description = description,
        type = notifType,
        duration = 5000,
    })
end

---@return nil
local function stopDoubleEvent()
    eventState = EVENT_STATE.INACTIVE
    print('^1[EVENTS] Double Money/XP Event Ended!^7')
    notifyAll('Double Event Ended', 'Double Money & XP event has ended.', 'info')
end

---@return nil
local function pauseDoubleEvent()
    eventState = EVENT_STATE.PAUSED
    print('^1[EVENTS] Double Money/XP Event Paused!^7')
    notifyAll('Double Event Ended', 'Double Money & XP event has ended.', 'info')
end

---@return nil
local function activateDoubleEvent()
    eventState = EVENT_STATE.ACTIVE
    notifyAll('Double Event Started!', 'Double Money & XP for the next 20 minutes!', 'success')
    SetTimeout(DURATION_MS, stopDoubleEvent)
end

---@return nil
local function startDoubleEvent()
    if eventState ~= EVENT_STATE.INACTIVE then return end
    activateDoubleEvent()
end

---@return nil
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
---@return nil
local function handleStartCommand(source)
    if eventState == EVENT_STATE.ACTIVE then
        lib.notify(source, { title = 'Event Already Active', description = 'Double Money/XP event is already active!', type = 'warning' })
        return
    end
    forceStartDoubleEvent()
    lib.notify(source, { title = 'Event Started', description = 'Double Money/XP event started for 20 minutes!', type = 'success' })
end

---@param source number
---@return nil
local function handleStopCommand(source)
    if eventState ~= EVENT_STATE.ACTIVE then
        lib.notify(source, { title = 'No Active Event', description = 'There is no active double Money/XP event!', type = 'warning' })
        return
    end
    pauseDoubleEvent()
    lib.notify(source, { title = 'Event Stopped', description = 'Double Money/XP event has been stopped!', type = 'success' })
end

---@param source number
---@return nil
local function handleStatusCommand(source)
    lib.notify(source, {
        title = 'Events Status',
        description = 'Double Money/XP Event: ' .. STATE_LABELS[eventState],
        type = 'info',
    })
end

lib.addCommand('startdoubleevent', {
    help = 'Start a double money/XP event for 20 minutes',
    restricted = 'group.admin',
}, handleStartCommand)

lib.addCommand('stopdoubleevent', {
    help = 'Stop the current double money/XP event',
    restricted = 'group.admin',
}, handleStopCommand)

lib.addCommand('eventsstatus', {
    help = 'Check the status of current events',
}, handleStatusCommand)

startDoubleEvent()
lib.cron.new('0 */2 * * *', startDoubleEvent)

return {
    getMoneyMultiplier = getMoneyMultiplier,
    getXPMultiplier = getXPMultiplier,
    startDoubleEvent = startDoubleEvent,
    forceStartDoubleEvent = forceStartDoubleEvent,
    stopDoubleEvent = stopDoubleEvent,
    pauseDoubleEvent = pauseDoubleEvent,
}
