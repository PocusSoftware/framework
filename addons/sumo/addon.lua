lib.addon.define({
    name = 'sumo',
    type = 'gamemode',
    -- Push everyone else off the platform, the last car on it wins the round.
    dependencies = { 'economy' },
    netevents = true,
    client = { 'client/main' },
    server = { 'server/main' },
})
