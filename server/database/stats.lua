---@param source string
local function AddPlayerDeath(source)
    local src = source
    local license = GetLicense(src)
    local data = MySQL.query.await('SELECT * FROM stats WHERE identifier = ?', {
        license,
    })

    if not data or not data[1] then
        MySQL.insert(
            'INSERT INTO stats (identifier, name, deaths) VALUES (?, ?, ?)', {
                license,
                GetPlayerName(src),
                1,
            })
        return
    end

    MySQL.update('UPDATE stats SET deaths = ? WHERE identifier = ?', {
        data[1].deaths + 1,
        license,
    })
end

---@param source string
local function AddPlayerKill(source)
    local src = source
    local license = GetLicense(src)
    local data = MySQL.query.await('SELECT * FROM stats WHERE identifier = ?', {
        license,
    })

    if not data or not data[1] then
        MySQL.insert(
            'INSERT INTO stats (identifier, name, kills) VALUES (?, ?, ?)', {
                license,
                GetPlayerName(src),
                1,
            })
        return
    end

    MySQL.update('UPDATE stats SET kills = ? WHERE identifier = ?', {
        data[1].kills + 1,
        license,
    })
end

---@param source string
---@return table|nil
local function GetPlayerStats(source)
    local src = source
    local license = GetLicense(src)
    local data = MySQL.query.await('SELECT * FROM stats WHERE identifier = ?', {
        license,
    })

    if not data or not data[1] then
        return nil
    end

    return data[1]
end

return {
    AddPlayerDeath = AddPlayerDeath,
    AddPlayerKill = AddPlayerKill,
    GetPlayerStats = GetPlayerStats,
}
