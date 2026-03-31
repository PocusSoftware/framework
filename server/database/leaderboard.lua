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
    local entries = {}

    local handle = StartFindKvp('stats:')
    if handle ~= -1 then
        repeat
            local key = FindKvp(handle)
            if key then
                local raw = GetResourceKvpString(key)
                if raw then
                    local data = json.decode(raw)
                    if data and (data.kills or 0) > 0 then
                        local license = key:sub(#'stats:' + 1)
                        entries[#entries + 1] = {
                            name = data.name or 'Unknown',
                            kills = math.floor(tonumber(data.kills) or 0),
                            license = license,
                        }
                    end
                end
            end
        until not key
        EndFindKvp(handle)
    end

    table.sort(entries, function(a, b) return a.kills > b.kills end)

    ---@type LeaderboardKillEntry[]
    local formatted = {}
    for i = 1, math.min(10, #entries) do
        formatted[i] = {
            rank = i,
            name = entries[i].name,
            kills = entries[i].kills,
            license = entries[i].license,
        }
    end

    return formatted
end

---@return LeaderboardDeathEntry[]
local function GetTopDeaths()
    local entries = {}

    local handle = StartFindKvp('stats:')
    if handle ~= -1 then
        repeat
            local key = FindKvp(handle)
            if key then
                local raw = GetResourceKvpString(key)
                if raw then
                    local data = json.decode(raw)
                    if data and (data.deaths or 0) > 0 then
                        local license = key:sub(#'stats:' + 1)
                        entries[#entries + 1] = {
                            name = data.name or 'Unknown',
                            deaths = data.deaths or 0,
                            license = license,
                        }
                    end
                end
            end
        until not key
        EndFindKvp(handle)
    end

    table.sort(entries, function(a, b) return a.deaths > b.deaths end)

    ---@type LeaderboardDeathEntry[]
    local formatted = {}
    for i = 1, math.min(10, #entries) do
        formatted[i] = {
            rank = i,
            name = entries[i].name,
            deaths = entries[i].deaths,
            license = entries[i].license,
        }
    end

    return formatted
end

---@type LeaderboardRepository
return {
    GetTopKills = GetTopKills,
    GetTopDeaths = GetTopDeaths,
}
