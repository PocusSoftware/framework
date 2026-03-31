---@class PlayerStats
---@field identifier string
---@field name string
---@field kills integer
---@field deaths integer

---@class StatsDatabase
---@field AddPlayerDeath fun(source: string)
---@field AddPlayerKill fun(source: string)
---@field GetPlayerStats fun(source: string): PlayerStats

---@param source string
local function AddPlayerDeath(source)
    local src = source
    local license = GetLicense(src)
    local raw = GetResourceKvpString('stats:' .. license)
    local data = raw and json.decode(raw) or {
        name = GetPlayerName(src) or 'Unknown',
        kills = 0,
        deaths = 0,
        money = 2000,
        xp = 0,
    }

    data.deaths = (data.deaths or 0) + 1
    SetResourceKvp('stats:' .. license, json.encode(data))
end

---@param source string
local function AddPlayerKill(source)
    local src = source
    local license = GetLicense(src)
    local raw = GetResourceKvpString('stats:' .. license)
    local data = raw and json.decode(raw) or {
        name = GetPlayerName(src) or 'Unknown',
        kills = 0,
        deaths = 0,
        money = 2000,
        xp = 0,
    }

    data.kills = (data.kills or 0) + 1
    SetResourceKvp('stats:' .. license, json.encode(data))
end

---@param source string
---@return PlayerStats
local function GetPlayerStats(source)
    local src = source
    local license = GetLicense(src)
    local raw = GetResourceKvpString('stats:' .. license)
    local data = raw and json.decode(raw)

    if not data then
        return {
            identifier = license,
            name = GetPlayerName(src) or 'Unknown',
            kills = 0,
            deaths = 0,
        }
    end

    return {
        identifier = license,
        name = data.name or GetPlayerName(src) or 'Unknown',
        kills = data.kills or 0,
        deaths = data.deaths or 0,
    }
end

---@type StatsDatabase
local Stats = {
    AddPlayerDeath = AddPlayerDeath,
    AddPlayerKill = AddPlayerKill,
    GetPlayerStats = GetPlayerStats,
}

return Stats
