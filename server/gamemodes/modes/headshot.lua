local modes = lib.require('server.gamemodes.modes')
local config = lib.require('shared.config')

modes.register({
    id = 'headshot',
    label = 'Headshot Only',
    requiredPlayers = 1,
    maxPlayers = 100,
    spawnPoints = config.FFA.coords,
    headshotOnly = true,
    events = {
    },
})
