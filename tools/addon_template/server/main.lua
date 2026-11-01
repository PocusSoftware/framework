-- Server only, never sent to clients. Use lib.gamemode, lib.game, lib.db and lib.hook instead of
-- requiring core modules.

lib.gamemode.register({
    id = 'example',
    label = lib.locale('example.label'),
    requiredPlayers = 2,
    rewards = { win = { xp = { min = 100, max = 150 } } },
    options = { music = 'MP_LTS' },
    events = {
        gameStarted = function(gameId)
            for _, player in ipairs(lib.game.getPlayers(gameId) or {}) do
                lib.emitClient(player, lib.CLIENT_EVENT.EXAMPLE_STATE, { running = true })
            end
        end,
    },
})
