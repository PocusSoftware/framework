local modes = elib.require('server.gamemodes.modes')

modes.register({
    id = 'doubles',
    label = '2 vs. 2',
    requiredPlayers = 4,
    locked = true,
    spawnPoints = {
        { vector4(963.8, -3110.0, 341.3, 0.0), vector4(963.8, -3100.0, 341.3, 0.0) },
        { vector4(963.8, -3040.0, 341.3, 180.0), vector4(963.8, -3050.0, 341.3, 180.0) },
    },
    events = {
    },
})
