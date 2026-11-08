core.addon.define({
    name = 'crewfight',
    version = '1.0.0',
    type = 'gamemode',
    dependencies = { crews = '>=1.0.0' },
    optionalDependencies = { economy = '>=1.0.0' },
    server = { 'server/main' },
})
