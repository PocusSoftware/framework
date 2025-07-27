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
    for i, data in ipairs(result) do
        table.insert(formatted, {
            rank = i,
            name = data.name or 'Unknown',
            kills = data.kills or 0,
            license = data.identifier,
        })
    end

    return formatted
end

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
    for i, data in ipairs(result) do
        table.insert(formatted, {
            rank = i,
            name = data.name or 'Unknown',
            deaths = data.deaths or 0,
            license = data.identifier,
        })
    end

    return formatted
end

lib.callback.register('enty_framework:server:getLeaderboards', function()
    return {
        kills = GetTopKills(),
        deaths = GetTopDeaths(),
    }
end)
