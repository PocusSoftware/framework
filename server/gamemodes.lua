local gamemodes = elib.require('server.gamemodes.modes')

gamemodes.register({
    id = 'ffa',
    label = 'FFA',
    spawnPoints = vec4(),
    events = {},
})

exports('registerGamemode', gamemodes.register)
exports('joinGamemode', gamemodes.join)
exports('leaveGamemode', gamemodes.leave)
