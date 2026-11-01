lib.addon.define({
    name = 'crews',
    type = 'feature',
    -- Persistent GTA Online style crews with a size cap, separate from game teams.
    netevents = true,
    client = { 'client/main' },
    server = { 'server/main' },
})
