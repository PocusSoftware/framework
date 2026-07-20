local modes = elib.require('server.gamemodes.modes')
local games = elib.require('server.gamemodes.games')

RegisterCommand('join', function(source, args)
    print(('player %s wants to join gamemode %s'):format(source, args[1]))

    if games.getFromPlayer(source) then
        print(('player %s is already in a game'):format(source))
        return
    end

    modes.join(args[1], source)
end, false)

RegisterCommand('leave', function(source)
    print(('player %s wants to leave gamemode'):format(source))

    local gameId = games.getFromPlayer(source)
    if gameId == nil then
        print(('player %s is not in a game'):format(source))
        return
    end

    print(('player %s is leaving game %s'):format(source, gameId))
    games.leave(source)
end, false)

exports('registerGamemode', modes.register)
exports('joinGamemode', modes.join)
exports('leaveGamemode', modes.leave)
