local dbLeaderboard = require('server.database.leaderboard')

local UPDATE_INTERVAL <const> = 30000

local function updateLeaderboards()
    if not dbLeaderboard.TakeChanged() then return end

    GlobalState:set('leaderboards', dbLeaderboard.GetLeaderboards(), true)
end

local function pollLeaderboards()
    while true do
        Wait(UPDATE_INTERVAL)
        updateLeaderboards()
    end
end

updateLeaderboards()
CreateThread(pollLeaderboards)
