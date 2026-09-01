local modes = lib.require('server.gamemodes.modes')
local games = lib.require('server.gamemodes.games')

local ARENA <const> = vector4(942.6111, -3075.3169, 341.2969, 308.1449)

modes.register({
    id = 'crewfight',
    label = 'Crew Fight (5v5)',
    requiredPlayers = 10,
    maxPlayers = 10,
    locked = true,
    spawnPoints = {
        { ARENA, ARENA, ARENA, ARENA, ARENA },
        { ARENA, ARENA, ARENA, ARENA, ARENA },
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
