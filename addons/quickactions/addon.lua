lib.addon.define({
    name = 'quickactions',
    type = 'feature',
    -- Medkit and armour hotkeys, in modes with `options.quickActions`.
    netevents = true,
    client = { 'client/main' },
    server = { 'server/main' },
})
