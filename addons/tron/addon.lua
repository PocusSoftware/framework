core.addon.define({
    name = 'tron',
    type = 'gamemode',
    dependencies = { 'economy' },
    netevents = true,
    client = { 'client/main' },
    server = { 'server/main' },
})
