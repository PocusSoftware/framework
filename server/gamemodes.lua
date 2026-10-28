local modes = require('server.gamemodes.modes')
local games = require('server.gamemodes.games')

lib.addCommand('join', {
    help = lib.locale('commands.join.help'),
    params = {
        {
            name = 'gamemode',
            type = 'string',
            help = lib.locale('commands.join.gamemode_help'),
        },
    },
}, function(source, args)
    print(('player %s wants to join gamemode %s'):format(source, args.gamemode))

    modes.leave(source)
    modes.join(args.gamemode, source)
end)

lib.addCommand('leave', {
    help = lib.locale('commands.leave.help'),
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
exports('endGame', games.endGame)
exports('spawnGameVehicle', games.spawnVehicle)
exports('getGameVehicles', games.getVehicles)
exports('deleteGameVehicle', games.deleteVehicle)
