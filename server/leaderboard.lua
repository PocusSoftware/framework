local dbLeaderboard = require('server.database.leaderboard')
local config = require('server.config')

local UPDATE_INTERVAL <const> = config.Leaderboard.updateInterval * 1000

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
