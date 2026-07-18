local dbStats = elib.require('server.database.stats')

elib.addCommand('stats', {
    help = elib.locale('commands.stats.help'),
}, function(source)
    local stats = dbStats.GetPlayerStats(source)

    if not stats then
        elib.notify(source, {
            title = elib.locale('stats.title'),
            description = elib.locale('stats.none'),
            type = 'error',
        })
        return
    end

    elib.notify(source, {
        title = elib.locale('stats.title'),
        description = elib.locale('stats.summary', stats.kills, stats.deaths),
        type = 'success',
    })
end)
