local client = require('addons.sumo.client.components')
local reactions = require('addons.sumo.client.reactions')
local hud = require('addons.sumo.client.hud')
local control = require('addons.sumo.client.control')
local arena = require('addons.sumo.client.arena')

lib.sounds.register({
    vehicleOut = { name = 'Vehicle_Destroyed', set = 'DLC_LOW2_Sumo_Soundset' },
})

local function setup(mode)
    mode:system(arena.update)
    mode:system(control.pickVehicle)
    mode:system(reactions.trackMyFighter)
    mode:system(reactions.markHudDirty)
    mode:system(reactions.lockSeatbelt)
    mode:system(reactions.reactToEliminations)
    mode:system(reactions.announceRoundStart)
    mode:system(reactions.announceSuddenDeath)
    mode:system(control.controlCarOrSpectate)
    mode:system(reactions.showRoundResult)
    mode:system(hud.drawZone)
    mode:system(hud.drawMatchHud)
end

lib.ecs.mode('sumo', setup)
lib.ecs.mode('sumo_remix', setup)

local function announcePedChange()
    local world = lib.ecs.worldOf()
    if world and (world.mode == 'sumo' or world.mode == 'sumo_remix') then
        world:emit(client.PedChanged)
    end
end

lib.onCache('ped', announcePedChange)
lib.onCache('vehicle', announcePedChange)
lib.onCache('spawned', announcePedChange)

lib.onClient(lib.CLIENT_EVENT.SUMO_SHOW_ROUND_RESULT, function(payload)
    local world = lib.ecs.worldOf()
    if world then
        world:emit(client.RoundResultReceived, payload.winner or 0)
    end
end)
