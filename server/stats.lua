local dbStats = lib.require('server.database.stats')

lib.addCommand('stats', {
    help = 'View your stats',
}, function(source, _, _)
    local stats = dbStats.GetPlayerStats(source)

    if not stats then
        lib.notify(source, {
            title = 'Stats',
            description = 'No stats found',
            type = 'error',
        })
        return
    end

    lib.notify(source, {
        title = 'Stats',
        description = ('Kills: %s | Deaths: %s'):format(stats.kills,
            stats.deaths),
        type = 'success',
    })
end)
