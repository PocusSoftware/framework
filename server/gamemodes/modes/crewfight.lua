local modes = require('server.gamemodes.modes')
local games = require('server.gamemodes.games')
local config = require('shared.config')
local serverConfig = require('server.config')

local FIGHT_SIZE <const> = serverConfig.Crews.fightSize

modes.register({
    id = 'crewfight',
    label = ('Crew Fight (%dv%d)'):format(FIGHT_SIZE, FIGHT_SIZE),
    requiredPlayers = FIGHT_SIZE * 2,
    joinPolicy = 'closed',
    rewards = serverConfig.Rewards.crewfight,
    teams = {
        { id = 'a', label = 'Crew A', spawnPoints = config.Arenas.crewfight.teamA },
        { id = 'b', label = 'Crew B', spawnPoints = config.Arenas.crewfight.teamB },
    },
    scoreLimit = serverConfig.Crews.fightScoreLimit,
    events = {
        playerLeft = function(gameId)
            games.endGame(gameId, {
                notify = { title = lib.locale('crewfight.match_ended_title'), description = lib.locale('crewfight.match_ended'), type = 'error' },
            })
        end,
    },
})
