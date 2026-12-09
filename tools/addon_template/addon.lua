core.addon.define({
    name = 'example',
    version = '0.1.0',
    repository = 'https://github.com/owner/example',
    type = 'gamemode',
    dependencies = {},
    optionalDependencies = { economy = '>=1.0.0' },
    netevents = true,
    shared = {},
    client = { 'client/main' },
    server = { 'server/main' },
})
