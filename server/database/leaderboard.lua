local stats = require('server.database.stats')
local config = require('server.config')

local table_sort = table.sort
local math_min = math.min
local math_floor = math.floor

local TOP_COUNT <const> = config.Leaderboard.topCount
local KEY_PREFIX_LEN <const> = #'stats:'

---@class LeaderboardKillEntry
---@field rank integer
---@field name string
---@field kills integer
---@field license string

---@class LeaderboardDeathEntry
---@field rank integer
---@field name string
---@field deaths integer
---@field license string

---@class Leaderboards
---@field kills LeaderboardKillEntry[]
---@field deaths LeaderboardDeathEntry[]

---@class LeaderboardRepository
---@field GetTopKills fun(): LeaderboardKillEntry[]
---@field GetTopDeaths fun(): LeaderboardDeathEntry[]
---@field GetLeaderboards fun(): Leaderboards
---@field TakeChanged fun(): boolean

local function byKills(a, b) return a.kills > b.kills end
local function byDeaths(a, b) return a.deaths > b.deaths end

---@return Leaderboards
local function GetLeaderboards()
    local killEntries, killCount = {}, 0
    local deathEntries, deathCount = {}, 0

    stats.forEach(function(key, data)
        local kills = data.kills or 0
        local deaths = data.deaths or 0
        if kills <= 0 and deaths <= 0 then return end

        local name = data.name or 'Unknown'
        local license = key:sub(KEY_PREFIX_LEN + 1)

        if kills > 0 then
            killCount += 1
            killEntries[killCount] = { name = name, kills = math_floor(tonumber(kills) or 0), license = license }
        end

        if deaths > 0 then
            deathCount += 1
            deathEntries[deathCount] = { name = name, deaths = deaths, license = license }
        end
    end)

    table_sort(killEntries, byKills)
    table_sort(deathEntries, byDeaths)

    ---@type LeaderboardKillEntry[]
    local kills = {}
    for i = 1, math_min(TOP_COUNT, killCount) do
        local e = killEntries[i]
        kills[i] = { rank = i, name = e.name, kills = e.kills, license = e.license }
    end

    ---@type LeaderboardDeathEntry[]
    local deaths = {}
    for i = 1, math_min(TOP_COUNT, deathCount) do
        local e = deathEntries[i]
        deaths[i] = { rank = i, name = e.name, deaths = e.deaths, license = e.license }
    end

    return { kills = kills, deaths = deaths }
end

---@return LeaderboardKillEntry[]
local function GetTopKills()
    return GetLeaderboards().kills
end

---@return LeaderboardDeathEntry[]
local function GetTopDeaths()
    return GetLeaderboards().deaths
end

---@type LeaderboardRepository
return {
    GetTopKills = GetTopKills,
    GetTopDeaths = GetTopDeaths,
    GetLeaderboards = GetLeaderboards,
    TakeChanged = stats.takeChanged,
}
