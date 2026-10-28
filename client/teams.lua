-- TEMP: team and role changes are only notified until the game state sync (PCS-114) shows them on the HUD.

lib.onClient(lib.CLIENT_EVENT.GAME_TEAM_ASSIGNED, function(payload)
    lib.cache.set('gameTeam', payload.team)

    if payload.label then
        lib.notify({ title = lib.locale('gamemodes.team_title'), description = lib.locale('gamemodes.team_assigned', payload.label), type = 'info' })
    end
end)

lib.onClient(lib.CLIENT_EVENT.GAME_ROLE_ASSIGNED, function(payload)
    lib.cache.set('gameRole', payload.role)

    if payload.role then
        lib.notify({ title = lib.locale('gamemodes.role_title'), description = lib.locale('gamemodes.role_assigned', payload.role), type = 'info' })
    end
end)

lib.onClient(lib.CLIENT_EVENT.GAME_ROLE_REVEALED, function(payload)
    local name = GetPlayerName(GetPlayerFromServerId(payload.player))
    lib.notify({ title = lib.locale('gamemodes.role_title'), description = lib.locale('gamemodes.role_revealed', name, payload.role), type = 'info' })
end)
