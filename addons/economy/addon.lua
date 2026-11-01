lib.addon.define({
    name = 'economy',
    type = 'feature',
    -- XP and levels (global), money per wallet, kills and deaths per stats group, leaderboards,
    -- and the double XP/money event. Modes that pay rewards depend on it.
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
