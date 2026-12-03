lib.onClient(lib.CLIENT_EVENT.CREW_UPDATED, function(payload)
    ---@cast payload ClientPayload.CrewUpdated
    lib.cache.set('crew', payload.crew)
end)

CreateThread(function()
    lib.cache.set('crew', lib.callback.await(lib.CALLBACK.GET_MY_CREW))
end)
