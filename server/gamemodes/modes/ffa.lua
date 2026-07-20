local modes = elib.require('server.gamemodes.modes')
local config = elib.require('shared.config')

modes.register({
    id = 'ffa',
    label = 'FFA',
    requiredPlayers = 1,
    maxPlayers = 100,
    spawnPoints = config.FFA.coords,
    events = {
    },
})
