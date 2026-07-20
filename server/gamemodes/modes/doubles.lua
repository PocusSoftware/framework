local modes = elib.require('server.gamemodes.modes')

modes.register({
    id = 'doubles',
    label = '2 vs. 2',
    requiredPlayers = 4,
    locked = true,
    spawnPoints = {
        { vector4(942.6111, -3075.3169, 341.2969, 308.1449), vector4(942.6111, -3075.3169, 341.2969, 308.1449) },
        { vector4(942.6111, -3075.3169, 341.2969, 308.1449), vector4(942.6111, -3075.3169, 341.2969, 308.1449) },
    },
    events = {
    },
})
