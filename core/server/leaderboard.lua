local dbLeaderboard = require('core.server.database.leaderboard')
local modes = require('core.server.gamemodes.modes')
local config = require('core.server.config')

local UPDATE_INTERVAL <const> = config.Leaderboard.updateInterval * 1000
local GLOBAL_GROUP <const> = dbLeaderboard.GLOBAL_GROUP

---@type table<string, true>
local published = {}

--- Publishes `leaderboards:<group>` for every group that changed or was never published.
local function updateLeaderboards()
    local changed = dbLeaderboard.TakeChanged()

    local groups = modes.getGroups()
    groups[#groups + 1] = GLOBAL_GROUP

    local stale = {}
    for i = 1, #groups do
        local group = groups[i]
        if changed[group] or not published[group] then
            stale[#stale + 1] = group
        end
    end

    dbLeaderboard.Rebuild(stale)

    for i = 1, #stale do
        local group = stale[i]
        published[group] = true
        GlobalState:set('leaderboards:' .. group, dbLeaderboard.GetLeaderboards(group), true)
    end
end

CreateThread(function()
    while true do
        updateLeaderboards()
        Wait(UPDATE_INTERVAL)
    end
end)
