lib.addon.define({
    name = 'duel',
    type = 'gamemode',
    -- One against one over a set number of rounds, in a closed arena.
    dependencies = { 'economy' },
    server = { 'server/main' },
})
