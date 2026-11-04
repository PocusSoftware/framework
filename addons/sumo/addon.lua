core.addon.define({
    name = 'sumo',
    type = 'gamemode',
    dependencies = { 'economy' },
    netevents = true,
    client = { 'client/main' },
    server = { 'server/main' },
})
