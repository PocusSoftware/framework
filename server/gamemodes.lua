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

-- TEMP: lets two testers share a team or try roles until a mode does it itself.
lib.addCommand('setteam', {
    help = lib.locale('commands.setteam.help'),
    restricted = true,
    params = {
        { name = 'target', type = 'playerId', help = lib.locale('commands.setteam.target_help') },
        { name = 'team', type = 'string', help = lib.locale('commands.setteam.team_help') },
    },
}, function(source, args)
    if not games.setTeam(args.target, args.team) then
        lib.notify(source, { title = lib.locale('gamemodes.team_title'), description = lib.locale('gamemodes.team_invalid', args.team), type = 'error' })
    end
end)

-- TEMP: see setteam.
lib.addCommand('setrole', {
    help = lib.locale('commands.setrole.help'),
    restricted = true,
    params = {
        { name = 'target', type = 'playerId', help = lib.locale('commands.setrole.target_help') },
        { name = 'role', type = 'string', help = lib.locale('commands.setrole.role_help'), optional = true },
    },
}, function(source, args)
    if not games.setRole(args.target, args.role) then
        lib.notify(source, { title = lib.locale('gamemodes.role_title'), description = lib.locale('gamemodes.not_in_game'), type = 'error' })
    end
end)

exports('registerGamemode', modes.register)
exports('joinGamemode', modes.join)
exports('leaveGamemode', modes.leave)
exports('endGame', games.endGame)
exports('spawnGameVehicle', games.spawnVehicle)
exports('getGameVehicles', games.getVehicles)
exports('deleteGameVehicle', games.deleteVehicle)
exports('getPlayerTeam', games.getTeam)
exports('setPlayerTeam', games.setTeam)
exports('getTeamPlayers', games.getTeamPlayers)
exports('getTeamScore', games.getTeamScore)
exports('addTeamScore', games.addTeamScore)
exports('setPlayerRole', games.setRole)
exports('getPlayerRole', games.getRole)
exports('getPlayersWithRole', games.getPlayersWithRole)
exports('creditGameDeath', games.creditDeath)
