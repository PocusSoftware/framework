local modes = require('server.gamemodes.modes')
local games = require('server.gamemodes.games')
local config = require('shared.config')
local serverConfig = require('server.config')

local TEAM_SIZE <const> = serverConfig.Doubles.teamSize

modes.register({
    id = 'doubles',
    label = ('%d vs. %d'):format(TEAM_SIZE, TEAM_SIZE),
    requiredPlayers = TEAM_SIZE * 2,
    joinPolicy = 'closed',
    rewards = serverConfig.Rewards.doubles,
    teams = {
        { id = 'a', label = 'Team A', spawnPoints = config.Arenas.doubles.teamA },
        { id = 'b', label = 'Team B', spawnPoints = config.Arenas.doubles.teamB },
    },
    scoreLimit = serverConfig.Doubles.scoreLimit,
    events = {
        playerLeft = function(gameId)
            games.endGame(gameId, {
                notify = { title = lib.locale('doubles.match_ended_title'), description = lib.locale('doubles.match_ended'), type = 'error' },
            })
        end,
    },
})
