---@return table
local function GetTopKills()
    local result = MySQL.query.await([[
        SELECT identifier, kills, name
        FROM stats
        WHERE kills > 0
        ORDER BY kills DESC
        LIMIT 10
    ]])

    if not result then return {} end

    local formatted = {}
    for i = 1, #result do
        local data = result[i]
        formatted[#formatted + 1] = {
            rank = i,
            name = data.name or 'Unknown',
            kills = data.kills or 0,
            license = data.identifier,
        }
    end

    return formatted
end

---@return table
local function GetTopDeaths()
    local result = MySQL.query.await([[
        SELECT identifier, deaths, name
        FROM stats
        WHERE deaths > 0
        ORDER BY deaths DESC
        LIMIT 10
    ]])

    if not result then return {} end

    local formatted = {}
    for i = 1, #result do
        local data = result[i]
        formatted[#formatted + 1] = {
            rank = i,
            name = data.name or 'Unknown',
            deaths = data.deaths or 0,
            license = data.identifier,
        }
    end

    return formatted
end

return {
    GetTopKills = GetTopKills,
    GetTopDeaths = GetTopDeaths,
}
