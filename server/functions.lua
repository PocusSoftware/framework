local lastTime = {}
local dbFunctions = lib.require('server.database.functions')

function SetCooldown(src, name, duration)
    local currentTime = os.time()
    lastTime[src] = lastTime[src] or {}
    if lastTime[src][name] and (currentTime - lastTime[src][name]) < duration then
        TriggerClientEvent('ox_lib:notify', src,
            {
                type = 'error',
                description = 'You must wait ' ..
                  duration .. ' seconds before doing that again.',
            })
        return false
    end
    lastTime[src][name] = currentTime
    return true
end

function GetLicense(source)
    return GetPlayerIdentifierByType(source, 'license')
end

lib.callback.register('enty_framework:server:GetPlayers', function(_, playerIds)
    local players = {}
    local allPlayers = playerIds or GetPlayers()
    for i = 1, #allPlayers do
        local playerId = allPlayers[i]

        players[playerId] = dbFunctions.GetPermanentId(playerId)
    end
    return players
end)
