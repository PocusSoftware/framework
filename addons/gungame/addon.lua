lib.addon.define({
    name = 'gungame',
    type = 'gamemode',
    -- Every kill moves the killer to the next weapon, the first through the list wins.
    dependencies = { 'economy' },
    server = { 'server/main' },
})
