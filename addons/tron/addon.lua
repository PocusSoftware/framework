lib.addon.define({
    name = 'tron',
    type = 'gamemode',
    -- Light cycles leaving deadly trails, with power ups and a closing zone.
    dependencies = { 'economy' },
    netevents = true,
    client = { 'client/main' },
    server = { 'server/main' },
})
