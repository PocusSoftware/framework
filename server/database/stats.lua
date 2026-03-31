local store = elib.require('server.database.store')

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
    local data = store.getStats(license, GetPlayerName(src))

    data.deaths = (data.deaths or 0) + 1
    store.flushStats(license)
end

---@param source string
local function AddPlayerKill(source)
    local src = source
    local license = GetLicense(src)
    local data = store.getStats(license, GetPlayerName(src))

    data.kills = (data.kills or 0) + 1
    store.flushStats(license)
end

---@param source string
---@return PlayerStats
local function GetPlayerStats(source)
    local src = source
    local license = GetLicense(src)
    local data = store.getStats(license, GetPlayerName(src))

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
