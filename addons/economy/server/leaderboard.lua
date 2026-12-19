local dbLeaderboard = require('addons.economy.server.database.leaderboard')
local config = require('addons.economy.config.server')

local UPDATE_INTERVAL <const> = config.Leaderboard.updateInterval * 1000
local GLOBAL_GROUP <const> = dbLeaderboard.GLOBAL_GROUP

---@type table<string, true>
local built = {}

local function updateLeaderboards()
    local changed = dbLeaderboard.TakeChanged()

    local groups = core.gamemode.getGroups()
    groups[#groups + 1] = GLOBAL_GROUP

    ---@type string[]
    local stale = {}
    for i = 1, #groups do
        local group = groups[i]
        if changed[group] or not built[group] then
            stale[#stale + 1] = group
        end
    end

    dbLeaderboard.Rebuild(stale)

    for i = 1, #stale do
        built[stale[i]] = true
    end
end

lib.tick.add(updateLeaderboards, UPDATE_INTERVAL)
