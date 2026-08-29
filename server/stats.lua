local dbStats = lib.require('server.database.stats')

lib.addCommand('stats', {
    help = lib.locale('commands.stats.help'),
}, function(source)
    local stats = dbStats.GetPlayerStats(source)

    if not stats then
        lib.notify(source, {
            title = lib.locale('stats.title'),
            description = lib.locale('stats.none'),
            type = 'error',
        })
        return
    end

    lib.notify(source, {
        title = lib.locale('stats.title'),
        description = lib.locale('stats.summary', stats.kills, stats.deaths),
        type = 'success',
    })
end)
