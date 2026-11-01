--- The player's synced level and XP, in the cache for everything that shows or uses them.

lib.onClient(lib.CLIENT_EVENT.XP_UPDATED, function(payload)
    lib.cache.set('progression', payload)
end)
