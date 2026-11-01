lib.addon.define({
    name = 'crewfight',
    type = 'gamemode',
    -- Crews challenge each other to a team fight in a closed arena.
    dependencies = { 'crews', 'economy' },
    server = { 'server/main' },
})
