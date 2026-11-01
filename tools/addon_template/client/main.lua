-- Runs only for players in a game of this mode: start threads in onEnter, let them end in onLeave.

lib.onClient(lib.CLIENT_EVENT.EXAMPLE_STATE, function(payload)
    if payload.running then
        lib.ui.feed(lib.locale('example.welcome'))
    end
end)

lib.gamemode.registerClient('example', {
    onEnter = function(game)
        lib.ui.feed(game.label or '')
    end,
    onLeave = function()
        lib.ui.closeMenu()
    end,
})
