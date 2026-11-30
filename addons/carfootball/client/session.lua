local effects = require('addons.carfootball.client.effects')
local aerial = require('addons.carfootball.client.aerial')
local ball = require('addons.carfootball.client.ball')
local vehicleControls = require('addons.carfootball.client.vehicle')

local SetPedConfigFlag = SetPedConfigFlag

local FLAG_FLY_THROUGH_WINDSCREEN <const> = 32

local session = {}

---@return boolean
function session.isActive()
    local world = lib.ecs.worldOf()
    return world ~= nil and world.mode == 'carfootball'
end

function session.lockSeatbelt()
    if session.isActive() then
        SetPedConfigFlag(lib.cache.ped, FLAG_FLY_THROUGH_WINDSCREEN, false)
    end
end

function session.reset()
    ball.reset()
    vehicleControls.reset()
    aerial.stop()
    aerial.clearDoubleJump()
    effects.stopAll()
    SetPedConfigFlag(lib.cache.ped, FLAG_FLY_THROUGH_WINDSCREEN, true)
end

return session
