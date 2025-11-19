local dbLeaderboard = lib.require('server.database.leaderboard')

RegisterNetEvent('enty_framework:server:requestLeaderboards', function()
    local source = source
    local data = {
        kills = dbLeaderboard.GetTopKills(),
        deaths = dbLeaderboard.GetTopDeaths(),
    }
    TriggerClientEvent('enty_framework:client:receiveLeaderboards', source, data)
end)
