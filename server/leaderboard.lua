local dbLeaderboard = elib.require('server.database.leaderboard')

local UPDATE_INTERVAL = 30000

---@return nil
local function updateLeaderboards()
    GlobalState:set('leaderboards', {
        kills = dbLeaderboard.GetTopKills(),
        deaths = dbLeaderboard.GetTopDeaths(),
    }, true)
end

---@return nil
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
