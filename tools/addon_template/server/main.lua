local games = core.game

core.gamemode.register({
    id = 'example',
    label = lib.locale('example.label'),
    requiredPlayers = 2,
    joinPolicy = 'closed',
    spawnPoints = {
        vec4(932.9821, -3076.0593, 341.2968, 268.8092),
        vec4(994.4987, -3075.9534, 341.2969, 92.1700),
    },
    loadout = { 'weapon_appistol' },
    rounds = { count = 1, duration = 90000 },
    extensions = {
        economy = { rewards = { win = { xp = { min = 100, max = 150 } } } },
    },
    options = { musicEvent = 'MP_LTS' },
    events = {
        gameStarted = function(gameId)
            games.emit(gameId, lib.CLIENT_EVENT.EXAMPLE_STATE, { running = true })
        end,
        playerLeft = function(gameId)
            games.endGame(gameId)
        end,
        matchEnded = function(gameId)
            for _, player in ipairs(games.getPlayers(gameId) or {}) do
                if (games.getStats(player) or 0) > 0 then
                    games.endGame(gameId, { winners = { player } })
                    return
                end
            end
            games.endGame(gameId, { draw = true })
        end,
    },
})
