local modes = elib.require('server.gamemodes.modes')
local games = elib.require('server.gamemodes.games')

local spawnIdx = 0

modes.register({
    id = 'ffa',
    label = 'FFA',
    requiredPlayers = 1,
    maxPlayers = 100,
    events = {
    },
})

modes.register({
    id = 'duel',
    label = '1 vs. 1',
    requiredPlayers = 2,
    locked = true,
    events = {
        playerJoined = function(_, player)
            print(('spawning player %s'):format(player))

            if spawnIdx % 2 == 0 then
                print('spawn 1')
                TriggerClientEvent('pocus_framework:client:spawn', player, vector4(963.8, -3110.0, 341.3, 0.0))
            else
                print('spawn 2')
                TriggerClientEvent('pocus_framework:client:spawn', player, vector4(963.8, -3040.0, 341.3, 180.0))
            end

            spawnIdx += 1
        end,
    },
})

modes.register({
    id = 'doubles',
    label = '2 vs. 2',
    requiredPlayers = 4,
    locked = true,
    events = {
    },
})

RegisterCommand('join', function(source, args)
    if games.getFromPlayer(source) then
        return
    end

    modes.join(args[1], source)
end, false)

RegisterCommand('leave', function(source)
    local gameId = games.getFromPlayer(source)
    if gameId == nil then
        return
    end

    games.leave(source)
end, false)

exports('registerGamemode', modes.register)
exports('joinGamemode', modes.join)
exports('leaveGamemode', modes.leave)
