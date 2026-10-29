local modes = require('server.gamemodes.modes')
local games = require('server.gamemodes.games')
local config = require('shared.config')
local serverConfig = require('server.config')

local TEAM_SIZE <const> = serverConfig.Doubles.teamSize

modes.register({
    id = 'doubles',
    label = ('Doubles (%d vs. %d)'):format(TEAM_SIZE, TEAM_SIZE),
    requiredPlayers = TEAM_SIZE * 2,
    joinPolicy = 'closed',
    loadout = { 'weapon_appistol' },
    rewards = serverConfig.Rewards.doubles,
    teams = {
        { id = 'a', label = 'Team A', spawnPoints = config.Arenas.doubles.teamA, hudColour = 9 }, -- HUD_COLOUR_BLUE
        { id = 'b', label = 'Team B', spawnPoints = config.Arenas.doubles.teamB, hudColour = 15 }, -- HUD_COLOUR_ORANGE
    },
    scoreLimit = serverConfig.Doubles.scoreLimit,
    events = {
        teamScored = function(gameId)
            local a, b = games.getTeamScore(gameId, 'a'), games.getTeamScore(gameId, 'b')
            for _, player in ipairs(games.getPlayers(gameId) or {}) do
                lib.notify(player, { title = lib.locale('doubles.title'), description = lib.locale('gamemodes.team_score', a, b), type = 'info' })
            end
        end,

        playerLeft = function(gameId)
            games.endGame(gameId, {
                notify = { title = lib.locale('doubles.match_ended_title'), description = lib.locale('doubles.match_ended'), type = 'error' },
            })
        end,
    },
})
