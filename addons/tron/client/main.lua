local client = require('addons.tron.client.components')
local trailMath = require('addons.tron.shared.trails')
local trails = require('addons.tron.client.trails')
local reactions = require('addons.tron.client.reactions')
local arena = require('addons.tron.client.arena')
local hud = require('addons.tron.client.hud')
local control = require('addons.tron.client.control')

lib.sounds.register({
    crash = { name = 'Crash', set = 'DLC_Biker_DL_Sounds' },
    boost = { name = 'Use_Boost', set = 'DLC_Biker_DL_Sounds' },
    hop = { name = 'Use_Bunnyhop', set = 'DLC_Biker_DL_Sounds' },
    zoned = { name = 'Use_Zoned', set = 'DLC_Biker_DL_Sounds' },
})

lib.ecs.mode('tron', function(mode)
    mode:system(reactions.trackRiders)
    mode:system(reactions.reactToRiderChanges)
    mode:system(reactions.releaseTrails)
    mode:system(reactions.announceSuddenDeath)
    mode:system(trails.recordTrailPoints)
    mode:system(trailMath.removeOldSegments)
    mode:system(trails.removeVanishedSegments)
    mode:system(control.controlBikeOrSpectate)
    mode:system(control.applyPowerup)
    mode:system(trails.drawTrails)
    mode:system(arena.drawPickups)
    mode:system(arena.drawZone)
    mode:system(hud.drawMatchHud)
    mode:system(control.showSpawnProtection)
end)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= lib.cache.resource then return end
    local world = lib.ecs.worldOf()
    if world and world.mode == 'tron' then world:dispose() end
end)

lib.onClient(lib.CLIENT_EVENT.TRON_KILL_RIDER, function()
    local vehicle = lib.cache.vehicle
    if vehicle then
        NetworkExplodeVehicle(vehicle, true, false, false)
    end
    SetEntityHealth(lib.cache.ped, 0)
end)

lib.onClient(lib.CLIENT_EVENT.TRON_APPLY_POWERUP, function(payload)
    local world = lib.ecs.worldOf()
    if world then
        world:emit(client.PowerupGranted, payload.kind)
    end
end)
