local dbLeaderboard = lib.require('server.database.leaderboard')

RegisterNetEvent('enty_framework:server:requestLeaderboards', function(source)
    local src = source
    local data = {
        kills = dbLeaderboard.GetTopKills(),
        deaths = dbLeaderboard.GetTopDeaths(),
    }
    TriggerClientEvent('enty_framework:client:receiveLeaderboards', src, data)
end)
