core.addon.define({
    name = 'carfootball',
    version = '1.0.0',
    type = 'gamemode',
    optionalDependencies = { economy = '>=1.0.0' },
    netevents = true,
    shared = { 'shared/field' },
    client = { 'client/main' },
    server = { 'server/main' },
})
