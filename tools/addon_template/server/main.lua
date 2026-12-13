
core.gamemode.register({
    id = 'example',
    label = lib.locale('example.label'),
    requiredPlayers = 2,
    extensions = {
        economy = { rewards = { win = { xp = { min = 100, max = 150 } } } },
    },
    options = { music = 'MP_LTS' },
    events = {
        gameStarted = function(gameId)
            for _, player in ipairs(core.game.getPlayers(gameId) or {}) do
                lib.emitClient(player, lib.CLIENT_EVENT.EXAMPLE_STATE, { running = true })
            end
        end,
    },
})
