local client = require('addons.prophunt.client.components')
local objects = require('addons.prophunt.client.objects')
local props = require('addons.prophunt.client.props')
local hunters = require('addons.prophunt.client.hunters')
local effects = require('addons.prophunt.client.effects')
local roundHud = require('addons.prophunt.client.hud')
local rounds = require('addons.prophunt.client.rounds')

lib.ecs.mode('prophunt', function(mode)
    mode:system(rounds.trackLocalPlayer)
    mode:system(rounds.announceRoundChanges)
    mode:system(props.releaseOwnPlacement)
    mode:system(props.resetPlacementOnSpawn)
    mode:system(hunters.controlHunter)
    mode:system(props.controlProp)
    mode:system(props.controlVisibility)
    mode:system(objects.flagOutsideObjects)
    mode:system(roundHud.rebuildRoundBars)
    mode:system(objects.syncDisguiseObjects)
    mode:system(objects.syncOwnDisguise)
    mode:system(objects.hideDisguisedPlayers)
    mode:system(objects.syncDecoys)
    mode:system(effects.playTaunts)
    mode:system(effects.showHitEffects)
    mode:system(roundHud.drawBlindHint)
    mode:system(roundHud.drawRoundHud)
    mode:system(objects.drawOutsideMarkers)
end)

lib.onClient(lib.CLIENT_EVENT.PROPHUNT_PLAY_TAUNT, function(payload)
    local world = lib.ecs.worldOf()
    if world and world.mode == 'prophunt' then
        world:emit(client.TauntHeard, payload.round, payload.sound, payload.x, payload.y, payload.z)
    end
end)

lib.onClient(lib.CLIENT_EVENT.PROPHUNT_SHOW_HIT, function(payload)
    local world = lib.ecs.worldOf()
    if world and world.mode == 'prophunt' then
        world:emit(client.PropShotSeen, payload.target, payload.hunter)
    end
end)

lib.onCache('spawned', function(spawned)
    local world = lib.ecs.worldOf()
    if world and world.mode == 'prophunt' then
        world:emit(client.SpawnedChanged, spawned)
    end
end)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= lib.cache.resource then return end

    local world = lib.ecs.worldOf()
    if world and world.mode == 'prophunt' then
        world:dispose()
    end
end)
