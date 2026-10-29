-- Roles are private, so they come in their own events instead of the game state.

local hud = require('client.nativehud')
local sounds = require('client.ui.sounds')

local ROLE_DURATION <const> = 4000

lib.onClient(lib.CLIENT_EVENT.GAME_ROLE_ASSIGNED, function(payload)
    lib.cache.set('gameRole', payload.role)

    if payload.role then
        sounds.play('role')
        hud.midsized(lib.locale('gamemodes.role_title'), lib.locale('gamemodes.role_assigned', payload.role), hud.HUD_COLOURS.red, ROLE_DURATION)
    end
end)

lib.onClient(lib.CLIENT_EVENT.GAME_ROLE_REVEALED, function(payload)
    local name = GetPlayerName(GetPlayerFromServerId(payload.player))
    hud.feed(lib.locale('gamemodes.role_revealed', name, payload.role))
end)
