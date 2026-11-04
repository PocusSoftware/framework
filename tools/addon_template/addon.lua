core.addon.define({
    name = 'example',
    version = '0.1.0',
    type = 'gamemode',
    dependencies = { 'economy' },
    optionalDependencies = {},
    netevents = true,
    shared = {},
    client = { 'client/main' },
    server = { 'server/main' },
})
