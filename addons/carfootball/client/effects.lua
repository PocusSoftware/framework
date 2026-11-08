local config = require('addons.carfootball.config.shared')
local state = require('addons.carfootball.client.state')
local ui = lib.ui

local VEHICLES <const> = config.CarFootball.vehicles
local MAX_EXHAUSTS <const> = 16
local FLAMES_OFFSET <const> = vec3(0.0, -2.3, 0.2) ---@type vector3 behind a car without exhaust bones
local WHEEL_BONES <const> = { 'wheel_lf', 'wheel_rf', 'wheel_lr', 'wheel_rr' }
local BEAM_OFFSETS <const> = { vec3(-0.8, 1.3, -0.4), vec3(0.8, 1.3, -0.4), vec3(-0.8, -1.3, -0.4), vec3(0.8, -1.3, -0.4) }
local BEAM_DROP <const> = vec3(0.0, 0.0, -0.2) ---@type vector3 below the wheel bone
local BEAM_ROTATION <const> = vec3(180.0, 0.0, 0.0) ---@type vector3 the steam jet points up by default

---@type integer? the car whose boost sound plays
local boostSoundVehicle
---@type integer[] looped flames out of every exhaust while boosting
local flames = {}
---@type boolean
local flamesWanted = false
---@type integer bumped on every change, a start still loading stops its flames when stale
local flamesId = 0
---@type integer[] looped steam jets under the car after a jump
local beams = {}
---@type boolean
local beamsWanted = false
---@type integer
local beamsId = 0

local effects = {}

---@param list integer[]
local function stopEffects(list)
    for i = 1, #list do
        ui.stopEffect(list[i])
    end
end

---@param vehicle integer 0 stops it on whatever car it played on
---@param active boolean
function effects.setBoostSound(vehicle, active)
    if active and boostSoundVehicle == vehicle then return end
    if not active and boostSoundVehicle == nil then return end

    if boostSoundVehicle and DoesEntityExist(boostSoundVehicle) then
        SetVehicleBoostActive(boostSoundVehicle, false)
    end
    boostSoundVehicle = nil

    if active and vehicle ~= 0 then
        SetVehicleBoostActive(vehicle, true)
        boostSoundVehicle = vehicle
    end
end

---@param vehicle integer
---@param active boolean
function effects.setBoostFlames(vehicle, active)
    if active == flamesWanted then return end
    flamesWanted = active
    flamesId += 1
    local id = flamesId

    if not active then
        stopEffects(flames)
        flames = {}
        return
    end

    CreateThread(function()
        local started = {}
        local burst = VEHICLES[state.vehicleIndex].boostSteam
        if burst then
            started[1] = ui.attachEffect('steam', vehicle, burst.offset, burst.rotation)
        end
        for i = 1, burst and 0 or MAX_EXHAUSTS do
            local bone = GetEntityBoneIndexByName(vehicle, i == 1 and 'exhaust' or ('exhaust_%d'):format(i))
            if bone ~= -1 then
                local position = GetWorldPositionOfEntityBone(vehicle, bone)
                started[#started + 1] = ui.attachEffect('nitrous', vehicle, GetOffsetFromEntityGivenWorldCoords(vehicle, position.x, position.y, position.z))
            end
        end
        if #started == 0 then
            started[1] = ui.attachEffect('nitrous', vehicle, FLAMES_OFFSET)
        end

        if id ~= flamesId then
            stopEffects(started)
            return
        end
        flames = started
    end)
end

---@param vehicle integer
---@param active boolean
function effects.setJumpBeams(vehicle, active)
    if active == beamsWanted then return end
    beamsWanted = active
    beamsId += 1
    local id = beamsId

    if not active then
        stopEffects(beams)
        beams = {}
        return
    end

    CreateThread(function()
        local started = {}
        for i = 1, #WHEEL_BONES do
            local bone = GetEntityBoneIndexByName(vehicle, WHEEL_BONES[i])
            local offset = BEAM_OFFSETS[i]
            if bone ~= -1 then
                local position = GetWorldPositionOfEntityBone(vehicle, bone)
                offset = GetOffsetFromEntityGivenWorldCoords(vehicle, position.x, position.y, position.z) + BEAM_DROP
            end
            started[#started + 1] = ui.attachEffect('steam', vehicle, offset, BEAM_ROTATION)
        end

        if id ~= beamsId then
            stopEffects(started)
            return
        end
        beams = started
    end)
end

function effects.stopAll()
    effects.setBoostFlames(0, false)
    effects.setJumpBeams(0, false)
    effects.setBoostSound(0, false)
end

return effects
