local modes = elib.require('server.gamemodes.modes')
local games = elib.require('server.gamemodes.games')

modes.register({
    id = 'doubles',
    label = '2 vs. 2',
    requiredPlayers = 4,
    locked = true,
    spawnPoints = {
        { vector4(942.6111, -3075.3169, 341.2969, 308.1449), vector4(942.6111, -3075.3169, 341.2969, 308.1449) },
        { vector4(942.6111, -3075.3169, 341.2969, 308.1449), vector4(942.6111, -3075.3169, 341.2969, 308.1449) },
    },
    events = {
        playerLeft = function(gameId)
            local players = games.getPlayers(gameId)
            if players == nil then
                return
            end

            for i = 1, #players do
                local remaining = players[i]
                elib.notify(remaining, { title = elib.locale('doubles.match_ended_title'), description = elib.locale('doubles.match_ended'), type = 'error' })
                games.leave(remaining)
            end
        end,
    },
})
