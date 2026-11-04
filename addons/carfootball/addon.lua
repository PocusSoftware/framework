core.addon.define({
    name = 'carfootball',
    type = 'gamemode',
    dependencies = { 'economy' },
    netevents = true,
    shared = { 'shared/field' },
    client = { 'client/main' },
    server = { 'server/main' },
})
