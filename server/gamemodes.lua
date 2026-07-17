local gamemodes = elib.require('server.gamemodes.modes')

gamemodes.register({
    id = 'ffa',
    label = 'FFA',
    requiredPlayers = 1,
    maxPlayers = 100,
    events = {
    },
})

gamemodes.register({
    id = 'duel',
    label = '1 vs. 1',
    requiredPlayers = 2,
    locked = true,
    events = {
    },
})

gamemodes.register({
    id = 'doubles',
    label = '2 vs 2',
    requiredPlayers = 4,
    locked = true,
    events = {
    },
})

exports('registerGamemode', gamemodes.register)
exports('joinGamemode', gamemodes.join)
exports('leaveGamemode', gamemodes.leave)
