local dbLeaderboard = lib.require('server.database.leaderboard')

local function updateLeaderboards()
    local data = {
        kills = dbLeaderboard.GetTopKills(),
        deaths = dbLeaderboard.GetTopDeaths(),
    }
    GlobalState:set('leaderboards', data, true)
end

CreateThread(function()
    while true do
        Wait(30000)
        updateLeaderboards()
    end
end)

AddEventHandler('onResourceStart', function(resourceName)
    if GetCurrentResourceName() ~= resourceName then return end
    updateLeaderboards()
end)
