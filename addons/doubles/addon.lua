lib.addon.define({
    name = 'doubles',
    type = 'gamemode',
    -- Two teams in a closed arena, the first to the score limit wins.
    dependencies = { 'economy' },
    server = { 'server/main' },
})
