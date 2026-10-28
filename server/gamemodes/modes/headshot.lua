local modes = require('server.gamemodes.modes')
local config = require('shared.config')

modes.register({
    id = 'headshot',
    label = 'Headshot Only',
    requiredPlayers = 1,
    maxPlayers = 100,
    spawnPoints = config.FFA.coords,
    economy = 'ffa',
    headshotOnly = true,
    events = {
    },
})
