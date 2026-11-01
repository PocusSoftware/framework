lib.addon.define({
    name = 'prophunt',
    type = 'gamemode',
    -- Props hide as world objects, hunters find and shoot them before time runs out.
    dependencies = { 'economy' },
    netevents = true,
    client = { 'client/main' },
    server = { 'server/main' },
})
