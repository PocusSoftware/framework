lib.onClient(lib.CLIENT_EVENT.CREW_UPDATED, function(payload)
    lib.cache.set('crew', payload.crew)
end)

CreateThread(function()
    lib.cache.set('crew', lib.callback.await(lib.CALLBACK.GET_MY_CREW))
end)
