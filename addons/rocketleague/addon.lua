lib.addon.define({
    name = 'rocketleague',
    type = 'gamemode',
    -- Car football: two teams, one ball, goals win.
    dependencies = { 'economy' },
    netevents = true,
    shared = { 'shared/field' },
    client = { 'client/main' },
    server = { 'server/main' },
})
