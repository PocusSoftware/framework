core.addon.define({
    name = 'example',
    version = '0.1.0',
    type = 'gamemode',
    dependencies = {},
    optionalDependencies = { economy = '>=1.0.0' },
    netevents = true,
    shared = {},
    client = { 'client/main' },
    server = { 'server/main' },
})
