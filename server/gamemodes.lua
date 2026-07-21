local modes = elib.require('server.gamemodes.modes')
local games = elib.require('server.gamemodes.games')

elib.addCommand('join', {
    help = elib.locale('commands.join.help'),
    params = {
        {
            name = 'gamemode',
            type = 'string',
            help = elib.locale('commands.join.gamemode_help'),
        },
    },
}, function(source, args)
    print(('player %s wants to join gamemode %s'):format(source, args.gamemode))

    modes.leave(source)
    modes.join(args.gamemode, source)
end)

elib.addCommand('leave', {
    help = elib.locale('commands.leave.help'),
}, function(source)
    print(('player %s wants to leave gamemode'):format(source))

    local gameId = games.getFromPlayer(source)
    if gameId == nil then
        print(('player %s is not in a game'):format(source))
        return
    end

    print(('player %s is leaving game %s'):format(source, gameId))
    games.leave(source)
end)

exports('registerGamemode', modes.register)
exports('joinGamemode', modes.join)
exports('leaveGamemode', modes.leave)
