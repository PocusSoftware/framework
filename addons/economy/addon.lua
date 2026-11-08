core.addon.define({
    name = 'economy',
    version = '1.0.0',
    type = 'feature',
    netevents = true,
    shared = { 'shared/progression' },
    client = { 'client/main' },
    server = {
        'server/main',
        'server/xp',
        'server/money',
        'server/stats',
        'server/leaderboard',
        'server/events_commands',
    },
})
