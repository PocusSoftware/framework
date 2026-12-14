local rules = require('addons.sumo.shared.rules')
local Config = require('addons.sumo.config.shared')
local sumo = require('addons.sumo.shared.components')
local client = require('addons.sumo.client.components')

local SUMO <const> = Config.Sumo
local SPECTATE_HEIGHT <const> = 25.0
local INPUT_VEH_EXIT <const> = 75
local INPUT_VEH_HANDBRAKE <const> = 76

local function controlCar()
    DisableControlAction(0, INPUT_VEH_EXIT, true)
    DisableControlAction(0, INPUT_VEH_HANDBRAKE, true)

    local vehicle = lib.cache.vehicle
    if vehicle then
        SetEntityInvincible(vehicle, true)
    end
end

local function parkSpectator()
    if not lib.cache.spawned or not IsEntityVisible(lib.cache.ped) then return end

    local center = SUMO.center
    SetEntityVisible(lib.cache.ped, false, false)
    SetEntityCollision(lib.cache.ped, false, false)
    SetEntityCoordsNoOffset(lib.cache.ped, center.x, center.y, center.z + SPECTATE_HEIGHT, false, false, false)
    FreezeEntityPosition(lib.cache.ped, true)
end

---@type EcsSystemSpec
local controlCarOrSpectate = {
    name = 'ControlCarOrSpectate',
    query = { with = { client.MyFighter } },
    resources = { read = { sumo.Match } },
    run = function(ctx)
        if ctx.count == 0 then return end

        local phase = ctx.resource(sumo.Match).phase
        if (phase == sumo.Phase.fighting or phase == sumo.Phase.suddenDeath) and not ctx.has(ctx.entities[1], sumo.Alive) then
            parkSpectator()
        else
            controlCar()
        end
    end,
}

---@type EcsSystemSpec
local pickVehicle = {
    name = 'PickVehicle',
    query = { with = { client.MyFighter, sumo.Fighter } },
    reads = { sumo.Fighter },
    resources = { read = { sumo.Match } },
    run = function(ctx)
        local match = ctx.resource(sumo.Match)
        if ctx.count == 0 or not rules.canPick(match.phase) then return end
        if lib.ui.isMenuOpen() then return end
        local layout = rules.layout(match)
        local vehicle = SUMO.vehicles[ctx.read(ctx.entities[1], sumo.Fighter, 'vehicle')]
        lib.ui.helpText(lib.locale('sumo.pick', lib.locale('sumo.' .. layout.name), vehicle.label, lib.locale('sumo.' .. vehicle.style)))
        local step = IsControlJustPressed(0, 175) and 1 or IsControlJustPressed(0, 174) and -1 or 0
        if step ~= 0 then
            lib.sounds.play('navLeftRight')
            lib.emitServer(lib.SERVER_EVENT.SUMO_PICK_VEHICLE, { step = step })
        end
    end,
}

return { controlCarOrSpectate = controlCarOrSpectate, pickVehicle = pickVehicle }
