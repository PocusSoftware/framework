local modes = core.gamemode
local games = core.game
local config = require('addons.doubles.config.shared')
local serverConfig = require('addons.doubles.config.server')

local TEAM_SIZE <const> = serverConfig.Doubles.teamSize

modes.register({
    id = 'doubles',
    options = { radioAnimation = false },
    label = lib.locale('doubles.label', TEAM_SIZE, TEAM_SIZE),
    requiredPlayers = TEAM_SIZE * 2,
    joinPolicy = 'closed',
    loadout = { 'weapon_appistol' },
    extensions = { economy = { rewards = serverConfig.Rewards.doubles } },
    teams = {
        { id = 'a', label = lib.locale('doubles.team_a'), spawnPoints = config.Arena.teamA, hudColour = 9 },
        { id = 'b', label = lib.locale('doubles.team_b'), spawnPoints = config.Arena.teamB, hudColour = 15 },
    },
    scoreLimit = serverConfig.Doubles.scoreLimit,
    events = {
        teamScored = function(gameId)
            local a, b = games.getTeamScore(gameId, 'a'), games.getTeamScore(gameId, 'b')
            for _, player in ipairs(games.getPlayers(gameId) or {}) do
                lib.notify(player, { title = lib.locale('doubles.title'), description = lib.locale('doubles.team_score', a, b), type = 'info' })
            end
        end,

        playerLeft = function(gameId)
            games.endGame(gameId, {
                notify = { title = lib.locale('doubles.match_ended_title'), description = lib.locale('doubles.match_ended'), type = 'error' },
            })
        end,
    },
})
