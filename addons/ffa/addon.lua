lib.addon.define({
    name = 'ffa',
    type = 'gamemode',
    -- FFA and its variants (first person, bodyshot, headshot only), sharing the ffa wallet.
    dependencies = { 'economy' },
    server = { 'server/main' },
})
