local dbLeaderboard = elib.require('server.database.leaderboard')

local UPDATE_INTERVAL <const> = 30000

local function updateLeaderboards()
    GlobalState:set('leaderboards', {
        kills = dbLeaderboard.GetTopKills(),
        deaths = dbLeaderboard.GetTopDeaths(),
    }, true)
end


local function pollLeaderboards()
    while true do
        Wait(UPDATE_INTERVAL)
        updateLeaderboards()
    end
end

CreateThread(pollLeaderboards)

AddEventHandler('onResourceStart', function(resourceName)
    if GetCurrentResourceName() ~= resourceName then return end
    updateLeaderboards()
end)
