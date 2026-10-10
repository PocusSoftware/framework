local modes = require('server.gamemodes.modes')
local config = require('shared.config')

modes.register({
    id = 'bodyshot',
    label = 'Bodyshot',
    requiredPlayers = 1,
    maxPlayers = 100,
    spawnPoints = config.FFA.coords,
    noCrits = true,
    events = {
    },
})
