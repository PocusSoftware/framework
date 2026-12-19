local stats = require('addons.economy.server.database.stats')
local config = require('addons.economy.config.server')

local table_sort = table.sort
local math_min = math.min
local math_floor = math.floor

local TOP_COUNT <const> = config.Leaderboard.topCount
local GLOBAL_GROUP <const> = stats.GLOBAL_GROUP

---@class LeaderboardKillEntry
---@field rank integer
---@field name string
---@field kills integer

---@class LeaderboardDeathEntry
---@field rank integer
---@field name string
---@field deaths integer

---@class Leaderboards
---@field kills LeaderboardKillEntry[]
---@field deaths LeaderboardDeathEntry[]

---@class LeaderboardRepository
---@field GLOBAL_GROUP string
---@field GetTopKills fun(group: string?): LeaderboardKillEntry[]
---@field GetTopDeaths fun(group: string?): LeaderboardDeathEntry[]
---@field GetLeaderboards fun(group: string?): Leaderboards
---@field Rebuild fun(groups: string[])
---@field TakeChanged fun(): table<string, true>

---@type table<string, Leaderboards>
local cached = {}

local function byKills(a, b) return a.kills > b.kills end
local function byDeaths(a, b) return a.deaths > b.deaths end

---@param entries {name:string, kills?:integer, deaths?:integer}[]
---@param count integer
---@param field 'kills'|'deaths'
---@return table[]
local function topEntries(entries, count, field)
    table_sort(entries, field == 'kills' and byKills or byDeaths)

    ---@type {rank:integer, name:string, kills?:integer, deaths?:integer}[]
    local top = {}
    for i = 1, math_min(TOP_COUNT, count) do
        local e = entries[i]
        if field == 'kills' then
            top[i] = { rank = i, name = e.name, kills = e.kills }
        else
            top[i] = { rank = i, name = e.name, deaths = e.deaths }
        end
    end
    return top
end

---@param groups string[] group ids, `GLOBAL_GROUP` for the totals over every group
local function Rebuild(groups)
    if #groups == 0 then return end

    ---@type table<string, { kills: table[], killCount: integer, deaths: table[], deathCount: integer }>
    local building = {}
    for i = 1, #groups do
        building[groups[i]] = { kills = {}, killCount = 0, deaths = {}, deathCount = 0 }
    end

    stats.forEach(function(_, data)
        local name = data.name or 'Unknown'

        for group, list in pairs(building) do
            local totals = group == GLOBAL_GROUP and data or data.groups and data.groups[group]
            if totals then
                local kills = math_floor(tonumber(totals.kills) or 0)
                local deaths = math_floor(tonumber(totals.deaths) or 0)

                if kills > 0 then
                    list.killCount += 1
                    list.kills[list.killCount] = { name = name, kills = kills }
                end

                if deaths > 0 then
                    list.deathCount += 1
                    list.deaths[list.deathCount] = { name = name, deaths = deaths }
                end
            end
        end
    end)

    for group, list in pairs(building) do
        cached[group] = {
            kills = topEntries(list.kills, list.killCount, 'kills'),
            deaths = topEntries(list.deaths, list.deathCount, 'deaths'),
        }
    end
end

---@param group string? defaults to the global totals
---@return Leaderboards
local function GetLeaderboards(group)
    group = group or GLOBAL_GROUP

    if not cached[group] then
        Rebuild({ group })
    end

    return cached[group]
end

---@param group string?
---@return LeaderboardKillEntry[]
local function GetTopKills(group)
    return GetLeaderboards(group).kills
end

---@param group string?
---@return LeaderboardDeathEntry[]
local function GetTopDeaths(group)
    return GetLeaderboards(group).deaths
end

---@type LeaderboardRepository
return {
    GLOBAL_GROUP = GLOBAL_GROUP,
    GetTopKills = GetTopKills,
    GetTopDeaths = GetTopDeaths,
    GetLeaderboards = GetLeaderboards,
    Rebuild = Rebuild,
    TakeChanged = stats.takeChanged,
}
