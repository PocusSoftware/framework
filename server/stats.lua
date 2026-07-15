local dbStats = elib.require('server.database.stats')

elib.addCommand('stats', {
    help = 'View your stats',
}, function(source)
    local stats = dbStats.GetPlayerStats(source)

    if not stats then
        elib.notify(source, {
            title = 'Stats',
            description = 'No stats found',
            type = 'error',
        })
        return
    end

    elib.notify(source, {
        title = 'Stats',
        description = ('Kills: %s | Deaths: %s'):format(stats.kills,
            stats.deaths),
        type = 'success',
    })
end)
