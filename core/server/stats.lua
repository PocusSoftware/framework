local dbStats = require('core.server.database.stats')
local games = require('core.server.gamemodes.games')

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

    local gameId = games.getFromPlayer(source)
    local group = gameId and games.getMode(gameId)?.group
    if not group then return end

    local groupStats = dbStats.GetPlayerStats(source, group)
    lib.notify(source, {
        title = lib.locale('stats.title'),
        description = lib.locale('stats.group_summary', group, groupStats.kills, groupStats.deaths),
        type = 'info',
    })
end)
