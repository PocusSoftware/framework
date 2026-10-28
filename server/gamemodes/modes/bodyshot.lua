local modes = require('server.gamemodes.modes')
local config = require('shared.config')
local serverConfig = require('server.config')

modes.register({
    id = 'bodyshot',
    label = 'Bodyshot',
    requiredPlayers = 1,
    maxPlayers = 100,
    spawnPoints = config.FFA.coords,
    economy = 'ffa',
    group = 'ffa',
    rewards = serverConfig.Rewards.ffa,
    noCrits = true,
    events = {
    },
})
