local dbLeaderboard = lib.require('server.database.leaderboard')

lib.callback.register('enty_framework:server:getLeaderboards', function()
    return {
        kills = dbLeaderboard.GetTopKills(),
        deaths = dbLeaderboard.GetTopDeaths(),
    }
end)
