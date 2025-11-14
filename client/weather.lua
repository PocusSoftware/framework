local currentTime = { hour = 12, minute = 0 }

local timeOptions = {
    { label = 'Dawn (6:00)', value = { hour = 6, minute = 0 } },
    { label = 'Morning (9:00)', value = { hour = 9, minute = 0 } },
    { label = 'Noon (12:00)', value = { hour = 12, minute = 0 } },
    { label = 'Afternoon (15:00)', value = { hour = 15, minute = 0 } },
    { label = 'Sunset (18:00)', value = { hour = 18, minute = 0 } },
    { label = 'Evening (21:00)', value = { hour = 21, minute = 0 } },
    { label = 'Night (0:00)', value = { hour = 0, minute = 0 } },
    { label = 'Late Night (3:00)', value = { hour = 3, minute = 0 } },
}

local function setTime(hour, minute)
    currentTime = { hour = hour, minute = minute }
    NetworkOverrideClockTime(hour, minute, 0)

    SetResourceKvp('time_hour', tostring(hour))
    SetResourceKvp('time_minute', tostring(minute))
end



local function openTimeSelectionMenu()
    local options = {}

    for i = 1, #timeOptions do
        local time = timeOptions[i]
        local isCurrent = currentTime['hour'] == time['value']['hour'] and
            currentTime['minute'] == time['value']['minute']
        table.insert(options, {
            ['title'] = time['label'],
            ['description'] = isCurrent and 'Currently selected' or
                'Select this time',
            ['onSelect'] = function()
                setTime(time['value']['hour'], time['value']['minute'])
                openTimeSelectionMenu()
            end,
        })
    end

    options[#options + 1] = {
        ['title'] = 'Back',
        ['description'] = 'Return to main menu',
        ['onSelect'] = function()
            openTimeMenu()
        end,
    }

    lib.registerContext({
        id = 'time_selection_menu',
        title = 'Time Selection',
        menu = 'time_menu',
        options = options,
    })
    lib.showContext('time_selection_menu')
end
local function openTimeMenu()
    lib.registerContext({
        id = 'time_menu',
        title = 'Time Control',
        options = {
            {
                title = 'Time Settings',
                description = 'Change time',
                onSelect = function()
                    openTimeSelectionMenu()
                end,
            },
        },
    })
    lib.showContext('time_menu')
end

RegisterCommand('ctime', function()
    openTimeMenu()
end, false)

RegisterKeyMapping('ctime', 'Open Time Menu', 'keyboard', 'F5')

CreateThread(function()
    Wait(1000)

    local savedHour = GetResourceKvpString('time_hour')
    local savedMinute = GetResourceKvpString('time_minute')

    if savedHour and savedMinute then
        currentTime.hour = tonumber(savedHour)
        currentTime.minute = tonumber(savedMinute)
    end
    setTime(currentTime.hour, currentTime.minute)
    NetworkOverrideClockTime(hour, minute, 0)
end)
