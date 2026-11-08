core.addon.define({
    name = 'prophunt',
    version = '1.0.0',
    type = 'gamemode',
    optionalDependencies = { economy = '>=1.0.0' },
    netevents = true,
    client = { 'client/main' },
    server = { 'server/main' },
})
