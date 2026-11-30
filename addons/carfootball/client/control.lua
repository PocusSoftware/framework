local carfootball = require('addons.carfootball.shared.components')
local client = require('addons.carfootball.client.components')
local ball = require('addons.carfootball.client.ball')
local vehicleControls = require('addons.carfootball.client.vehicle')

local updateOwnership = ball.updateOwnership
local updateVehicleControls = vehicleControls.update

---@type EcsSystemSpec
local controlBall = {
    name = 'ControlBall',
    phase = 'write',
    query = { with = { carfootball.Ball } },
    reads = { carfootball.Ball },
    resources = { read = { carfootball.Match } },
    run = function(ctx)
        if not carfootball.inPlay(ctx.resource(carfootball.Match).phase) then return end

        local balls = ctx.view(carfootball.Ball) --[[@as CarFootballBallStore]]
        updateOwnership(ctx.count > 0 and balls.netId[balls.slot[ctx.entities[1]]] or nil)
    end,
}

---@type EcsSystemSpec
local controlVehicle = {
    name = 'ControlVehicle',
    phase = 'write',
    resources = { read = { carfootball.VehicleChoice }, write = { client.LocalDriver } },
    run = function(ctx)
        updateVehicleControls(ctx.resource(client.LocalDriver), ctx.resource(carfootball.VehicleChoice).vehicleIndex)
    end,
}

return { controlBall = controlBall, controlVehicle = controlVehicle }
