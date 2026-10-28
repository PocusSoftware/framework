local modes = require('server.gamemodes.modes')
local games = require('server.gamemodes.games')
local config = require('shared.config')
local serverConfig = require('server.config')

modes.register({
    id = 'crewfight',
    label = 'Crew Fight (5v5)',
    requiredPlayers = 10,
    maxPlayers = 10,
    joinPolicy = 'closed',
    rewards = serverConfig.Rewards.crewfight,
    spawnPoints = {
        config.Arenas.crewfight.teamA,
        config.Arenas.crewfight.teamB,
    },
    events = {
        playerLeft = function(gameId)
            games.endGame(gameId, {
                notify = { title = lib.locale('crewfight.match_ended_title'), description = lib.locale('crewfight.match_ended'), type = 'error' },
            })
        end,
    },
})
