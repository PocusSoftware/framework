local config = require('addons.carfootball.config.shared')
local client = require('addons.carfootball.client.components')
local effects = require('addons.carfootball.client.effects')
local session = require('addons.carfootball.client.session')
local reactions = require('addons.carfootball.client.reactions')
local matchHud = require('addons.carfootball.client.hud')
local control = require('addons.carfootball.client.control')

lib.sounds.register({
    hop = { name = 'Use_Bunnyhop', set = 'DLC_Biker_DL_Sounds' },
    goal = { name = 'Score_Goal', set = 'DLC_AW_BB_Sounds' },
    ballPop = { name = 'Bomb_Ball_Explode', set = 'DLC_AW_BB_Sounds' },
    kickoff = { name = 'Period_Start', set = 'DLC_AW_BB_Sounds' },
    periodOver = { name = 'Period_Over', set = 'DLC_AW_BB_Sounds' },
})

local FIELD <const> = config.CarFootball

lib.ecs.mode('carfootball', function(mode)
    mode:system(reactions.trackDriver)
    mode:system(reactions.announceBall)
    mode:system(reactions.announceOvertime)
    mode:system(reactions.celebrateGoals)
    mode:system(reactions.refillBoost)
    mode:system(matchHud.drawMatchHud)
    mode:system(control.controlBall)
    mode:system(matchHud.drawVehicleSelection)
    mode:system(control.controlVehicle)
end)

lib.onCache('ped', session.lockSeatbelt)
lib.onCache('vehicle', session.lockSeatbelt)
lib.onCache('spawned', session.lockSeatbelt)

lib.onCache('spawned', function(spawned)
    local world = lib.ecs.worldOf()
    if spawned and world and world.mode == 'carfootball' then
        world:emit(client.DriverSpawned)
    end
end)

lib.onClient(lib.CLIENT_EVENT.ROCKET_CELEBRATE_GOAL, function(payload)
    local world = lib.ecs.worldOf()
    if world then
        world:emit(client.GoalAnnounced, payload.team, payload.coords)
    end
end)

CreateThread(function()
    while not NetworkIsSessionStarted() do
        Wait(100)
    end
    if IsIplActive(FIELD.ipl) then
        RemoveIpl(FIELD.ipl)
        Wait(500)
    end
    RequestIpl(FIELD.ipl)
end)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= lib.cache.resource then return end

    effects.stopAll()
    RemoveIpl(FIELD.ipl)
end)
