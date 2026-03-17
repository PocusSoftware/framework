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

    ---@type PlayerStats[]
    local data = MySQL.query.await('SELECT * FROM stats WHERE identifier = ?', {
        license,
    }) or {}

    if not data[1] then
        MySQL.insert(
            'INSERT INTO stats (identifier, name, kills, deaths) VALUES (?, ?, ?, ?)', {
                license,
                GetPlayerName(src),
                0,
                1,
            })
        return
    end

    MySQL.update('UPDATE stats SET deaths = ? WHERE identifier = ?', {
        (data[1].deaths or 0) + 1,
        license,
    })
end

---@param source string
local function AddPlayerKill(source)
    local src = source
    local license = GetLicense(src)

    ---@type PlayerStats[]
    local data = MySQL.query.await('SELECT * FROM stats WHERE identifier = ?', {
        license,
    }) or {}

    if not data[1] then
        MySQL.insert(
            'INSERT INTO stats (identifier, name, kills, deaths) VALUES (?, ?, ?, ?)', {
                license,
                GetPlayerName(src),
                1,
                0,
            })
        return
    end

    MySQL.update('UPDATE stats SET kills = ? WHERE identifier = ?', {
        (data[1].kills or 0) + 1,
        license,
    })
end

---@param source string
---@return PlayerStats
local function GetPlayerStats(source)
    local src = source
    local license = GetLicense(src)

    ---@type PlayerStats[]
    local data = MySQL.query.await('SELECT * FROM stats WHERE identifier = ?', {
        license,
    }) or {}

    if not data[1] then
        return {
            identifier = license,
            name = GetPlayerName(src),
            kills = 0,
            deaths = 0,
        }
    end

    return {
        identifier = data[1].identifier,
        name = data[1].name,
        kills = data[1].kills or 0,
        deaths = data[1].deaths or 0,
    }
end

---@type StatsDatabase
local Stats = {
    AddPlayerDeath = AddPlayerDeath,
    AddPlayerKill = AddPlayerKill,
    GetPlayerStats = GetPlayerStats,
}

return Stats
