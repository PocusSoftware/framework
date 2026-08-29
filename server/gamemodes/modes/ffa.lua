local modes = lib.require('server.gamemodes.modes')
local config = lib.require('shared.config')

modes.register({
    id = 'ffa',
    label = 'FFA',
    requiredPlayers = 1,
    maxPlayers = 100,
    spawnPoints = config.FFA.coords,
    events = {
    },
})
