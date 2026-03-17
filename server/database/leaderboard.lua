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

---@class LeaderboardRepository
---@field GetTopKills fun(): LeaderboardKillEntry[]
---@field GetTopDeaths fun(): LeaderboardDeathEntry[]

---@return LeaderboardKillEntry[]
local function GetTopKills()
    local result = MySQL.query.await([[
        SELECT identifier, kills, name
        FROM stats
        WHERE kills > 0
        ORDER BY kills DESC
        LIMIT 10
    ]]) or {}

    if type(result) ~= 'table' then
        return {}
    end

    ---@type LeaderboardKillEntry[]
    local formatted = {}
    for i = 1, #result do
        local data = result[i] or {}
        formatted[#formatted + 1] = {
            rank = i,
            name = data.name or 'Unknown',
            kills = math.floor(tonumber(data.kills) or 0),
            license = data.identifier or '',
        }
    end

    return formatted
end

---@return LeaderboardDeathEntry[]
local function GetTopDeaths()
    local result = MySQL.query.await([[
        SELECT identifier, deaths, name
        FROM stats
        WHERE deaths > 0
        ORDER BY deaths DESC
        LIMIT 10
    ]]) or {}

    if type(result) ~= 'table' then
        return {}
    end

    ---@type LeaderboardDeathEntry[]
    local formatted = {}
    for i = 1, #result do
        local data = result[i] or {}
        formatted[#formatted + 1] = {
            rank = i,
            name = data.name or 'Unknown',
            deaths = data.deaths or 0,
            license = data.identifier or '',
        }
    end

    return formatted
end

---@type LeaderboardRepository
return {
    GetTopKills = GetTopKills,
    GetTopDeaths = GetTopDeaths,
}
