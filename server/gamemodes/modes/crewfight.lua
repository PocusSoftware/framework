local modes = require('server.gamemodes.modes')
local games = require('server.gamemodes.games')
local config = require('shared.config')
local serverConfig = require('server.config')

modes.register({
    id = 'crewfight',
    label = 'Crew Fight (5v5)',
    requiredPlayers = 10,
    maxPlayers = 10,
    locked = true,
    rewards = serverConfig.Rewards.crewfight,
    spawnPoints = {
        config.Arenas.crewfight.teamA,
        config.Arenas.crewfight.teamB,
    },
    events = {
        playerLeft = function(gameId)
            local players = games.getPlayers(gameId)
            if players == nil then
                return
            end

            local matchPlayers = {}
            for i = 1, #players do
                matchPlayers[i] = players[i]
            end

            for i = 1, #matchPlayers do
                local remaining = matchPlayers[i]
                lib.notify(remaining, { title = lib.locale('crewfight.match_ended_title'), description = lib.locale('crewfight.match_ended'), type = 'error' })
                games.leave(remaining)
            end
        end,
    },
})
