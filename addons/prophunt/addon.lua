core.addon.define({
    name = 'prophunt',
    type = 'gamemode',
    dependencies = { 'economy' },
    netevents = true,
    client = { 'client/main' },
    server = { 'server/main' },
})
