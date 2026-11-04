core.addon.define({
    name = 'weaponshop',
    type = 'feature',
    dependencies = { 'economy' },
    netevents = true,
    client = { 'client/main' },
    server = { 'server/main' },
})
