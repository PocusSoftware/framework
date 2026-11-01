--- The synced game state every mode reads from the cache, and the first person lock for modes
--- that want it. What the UI shows of it lives in the UI pack.

local FIRST_PERSON_VIEW_MODE <const> = 4

lib.onClient(lib.CLIENT_EVENT.GAME_STATE, function(payload)
    if payload.mode == nil then
        lib.cache.set('game', nil)
        lib.cache.set('gameTeam', nil)
        return
    end

    lib.cache.set('game', payload)
    lib.cache.set('gameTeam', payload.team)
end)

lib.onCache('game', lib.activeLoop(function() return lib.cache.game?.firstPerson end, function()
    SetFollowPedCamViewMode(FIRST_PERSON_VIEW_MODE)
end))
