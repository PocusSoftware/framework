lib.addon.define({
    name = 'weaponshop',
    type = 'feature',
    -- Owned weapons, the shop (F6) and attachments, paid from the mode's wallet. Modes open it
    -- with `options.weaponShop`.
    dependencies = { 'economy' },
    netevents = true,
    client = { 'client/main' },
    server = { 'server/main' },
})
