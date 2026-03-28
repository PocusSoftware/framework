local dbFunctions = elib.require('server.database.functions')

---@param source string
---@return string|nil
function GetLicense(source)
    return GetPlayerIdentifierByType(source, 'license')
end

elib.callback.register('pocus_framework:server:GetPlayers', function()
    local players = {}
    local allPlayers = GetPlayers()
    for i = 1, #allPlayers do
        local playerId = allPlayers[i]
        players[playerId] = dbFunctions.GetPermanentId(playerId)
    end
    return players
end)
