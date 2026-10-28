local modes = require('server.gamemodes.modes')
local games = require('server.gamemodes.games')
local config = require('shared.config')
local serverConfig = require('server.config')

modes.register({
    id = 'doubles',
    label = '2 vs. 2',
    requiredPlayers = 4,
    joinPolicy = 'closed',
    rewards = serverConfig.Rewards.doubles,
    spawnPoints = {
        config.Arenas.doubles.teamA,
        config.Arenas.doubles.teamB,
    },
    events = {
        playerLeft = function(gameId)
            games.endGame(gameId, {
                notify = { title = lib.locale('doubles.match_ended_title'), description = lib.locale('doubles.match_ended'), type = 'error' },
            })
        end,
    },
})
