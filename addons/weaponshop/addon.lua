core.addon.define({
    name = 'weaponshop',
    version = '1.0.0',
    type = 'feature',
    dependencies = { economy = '>=1.0.0' },
    netevents = true,
    client = { 'client/main' },
    server = { 'server/main' },
})
