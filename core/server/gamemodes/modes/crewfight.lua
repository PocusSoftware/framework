local modes = require('core.server.gamemodes.modes')
local games = require('core.server.gamemodes.games')
local config = require('core.shared.config')
local serverConfig = require('core.server.config')

local FIGHT_SIZE <const> = serverConfig.Crews.fightSize

modes.register({
    id = 'crewfight',
    label = ('Crew Fight (%dv%d)'):format(FIGHT_SIZE, FIGHT_SIZE),
    requiredPlayers = FIGHT_SIZE * 2,
    joinPolicy = 'closed',
    loadout = { 'weapon_appistol' },
    rewards = serverConfig.Rewards.crewfight,
    teams = {
        { id = 'a', label = 'Crew A', spawnPoints = config.Arenas.crewfight.teamA, hudColour = 9 }, -- HUD_COLOUR_BLUE
        { id = 'b', label = 'Crew B', spawnPoints = config.Arenas.crewfight.teamB, hudColour = 15 }, -- HUD_COLOUR_ORANGE
    },
    scoreLimit = serverConfig.Crews.fightScoreLimit,
    events = {
        teamScored = function(gameId)
            local a, b = games.getTeamScore(gameId, 'a'), games.getTeamScore(gameId, 'b')
            for _, player in ipairs(games.getPlayers(gameId) or {}) do
                lib.notify(player, { title = lib.locale('crewfight.title'), description = lib.locale('gamemodes.team_score', a, b), type = 'info' })
            end
        end,

        playerLeft = function(gameId)
            games.endGame(gameId, {
                notify = { title = lib.locale('crewfight.match_ended_title'), description = lib.locale('crewfight.match_ended'), type = 'error' },
            })
        end,
    },
})
