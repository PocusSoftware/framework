local doubleEventActive = false
local doubleEventPaused = false
local doubleEventMultiplier = 2.0

local function StartDoubleEvent(force)
    if doubleEventActive then return end
    if doubleEventPaused and not force then return end
    doubleEventActive = true
    doubleEventPaused = false
    print('^2[EVENTS] Double Money/XP Event Started!^7')
    TriggerClientEvent('ox_lib:notify', -1, {
        title = 'Double Event Started!',
        description = 'Double Money & XP for the next 20 minutes!',
        type = 'success',
        duration = 5000,
    })
    SetTimeout(1200000, StopDoubleEvent)
end

local function StopDoubleEvent(pause)
    doubleEventActive = false
    doubleEventPaused = pause or false
    print('^1[EVENTS] Double Money/XP Event Ended!^7')
    TriggerClientEvent('ox_lib:notify', -1, {
        title = 'Double Event Ended',
        description = 'Double Money & XP event has ended.',
        type = 'info',
        duration = 5000,
    })
end

local function GetMoneyMultiplier()
    return doubleEventActive and doubleEventMultiplier or 1.0
end

local function GetXPMultiplier()
    return doubleEventActive and doubleEventMultiplier or 1.0
end

lib.addCommand('startdoubleevent', {
    help = 'Start a double money/XP event for 20 minutes',
    restricted = 'group.admin',
}, function(source)
    if not doubleEventActive then
        StartDoubleEvent(true)
        lib.notify(source, { title = 'Event Started', description = 'Double Money/XP event started for 20 minutes!', type = 'success' })
    else
        lib.notify(source, { title = 'Event Already Active', description = 'Double Money/XP event is already active!', type = 'warning' })
    end
end)

lib.addCommand('stopdoubleevent', {
    help = 'Stop the current double money/XP event',
    restricted = 'group.admin',
}, function(source)
    if doubleEventActive then
        StopDoubleEvent(true)
        lib.notify(source, { title = 'Event Stopped', description = 'Double Money/XP event has been stopped!', type = 'success' })
    else
        lib.notify(source, { title = 'No Active Event', description = 'There is no active double Money/XP event!', type = 'warning' })
    end
end)

lib.addCommand('eventsstatus', {
    help = 'Check the status of current events',
}, function(source)
    lib.notify(source, { title = 'Events Status', description = 'Double Money/XP Event: ' .. (doubleEventActive and 'Active' or 'Inactive'), type = 'info' })
end)

StartDoubleEvent()
lib.cron.new('0 */2 * * *', function()
    StartDoubleEvent()
end)

return {
    GetMoneyMultiplier = GetMoneyMultiplier,
    GetXPMultiplier = GetXPMultiplier,
    StartDoubleEvent = StartDoubleEvent,
    StopDoubleEvent = StopDoubleEvent,
}
