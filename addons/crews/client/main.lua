--- The player's crew in the cache (`crew`), for everything that shows it, e.g. the overhead
--- crew tags.

lib.onClient(lib.CLIENT_EVENT.CREW_UPDATED, function(payload)
    lib.cache.set('crew', payload.crew)
end)

CreateThread(function()
    lib.cache.set('crew', lib.callback.await(lib.CALLBACK.GET_MY_CREW))
end)
