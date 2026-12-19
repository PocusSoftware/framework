local config = require('addons.carfootball.config.shared')
local effects = require('addons.carfootball.client.effects')
local aerial = require('addons.carfootball.client.aerial')
local ball = require('addons.carfootball.client.ball')
local setBoostFlames, setJumpBeams, setBoostSound = effects.setBoostFlames, effects.setJumpBeams, effects.setBoostSound
local updateAerial = aerial.update
local bounceOffWalls = ball.bounceOffWalls

local FIELD <const> = config.CarFootball
local BOOST <const> = FIELD.boost
local SLIDE <const> = FIELD.superslide
local VEHICLES <const> = FIELD.vehicles
local CAR_WALL_MARGIN <const> = 1.5 ---@type number
local STEER_DEADZONE <const> = 0.1

local INPUT_VEH_MOVE_LR <const> = 59
local INPUT_VEH_AIM <const> = 68
local INPUT_VEH_ATTACK <const> = 69
local INPUT_VEH_ATTACK2 <const> = 70
local INPUT_VEH_ACCELERATE <const> = 71
local INPUT_VEH_BRAKE <const> = 72
local INPUT_VEH_EXIT <const> = 75
local INPUT_VEH_HANDBRAKE <const> = 76
local INPUT_VEH_HORN <const> = 86
local INPUT_SPRINT <const> = 21
local INPUT_VEH_ROCKET_BOOST <const> = 351

---@type integer?
local tunedVehicle

local vehicleControls = {}

---@param vehicle integer
---@param vehicleIndex integer
local function applyVehicleTuning(vehicle, vehicleIndex)
    SetVehicleFixed(vehicle)
    SetVehicleCanBeVisiblyDamaged(vehicle, false)
    SetVehicleCanDeformWheels(vehicle, false)
    SetVehicleCanBreak(vehicle, false)
    SetVehicleTyresCanBurst(vehicle, false)
    SetVehicleStrong(vehicle, true)

    local handling = VEHICLES[vehicleIndex].handling
    if not handling then return end

    ---@type string?
    local last
    if handling.fTractionCurveMin and handling.fTractionCurveMax then
        local stockMin = GetVehicleHandlingFloat(vehicle, 'CHandlingData', 'fTractionCurveMin')
        last = handling.fTractionCurveMax > stockMin and 'fTractionCurveMin' or 'fTractionCurveMax'
    end
    for name, value in pairs(handling) do
        if name ~= last then
            SetVehicleHandlingFloat(vehicle, 'CHandlingData', name, value + 0.0)
        end
    end
    if last then SetVehicleHandlingFloat(vehicle, 'CHandlingData', last, handling[last] + 0.0) end
end

---@param vehicle integer
---@param vx number
---@param vy number
---@param vz number
---@param fx number
---@param fy number
---@param frameTime number
---@return number vx, number vy, number vz
local function applyGrip(vehicle, vx, vy, vz, fx, fy, frameTime)
    if not IsVehicleOnAllWheels(vehicle) then
        return vx, vy, vz
    end

    local flat = math.sqrt(fx * fx + fy * fy)
    if flat < 1e-4 then
        return vx, vy, vz
    end
    local rx, ry = fy / flat, -fx / flat

    local sliding = IsDisabledControlPressed(0, INPUT_SPRINT)
    local sideways = vx * rx + vy * ry
    local grip = (sliding and SLIDE.grip or FIELD.grip) * frameTime
    local cut = sideways * (grip < 1.0 and grip or 1.0)
    vx, vy = vx - rx * cut, vy - ry * cut
    SetEntityVelocity(vehicle, vx, vy, vz)

    if not sliding then
        return vx, vy, vz
    end

    local steer = GetDisabledControlNormal(0, INPUT_VEH_MOVE_LR)
    local speed = math.sqrt(vx * vx + vy * vy)
    if math.abs(steer) > STEER_DEADZONE and speed >= SLIDE.minSpeed then
        local ratio = speed / SLIDE.fullSpeed
        local turn = SLIDE.turnRate * (ratio < 1.0 and ratio or 1.0)
        SetEntityAngularVelocity(vehicle, 0.0, 0.0, -steer * turn)
    end
    return vx, vy, vz
end

---@type integer?
local rocketVehicle
local hasRocket = false

---@param vehicle integer
---@param vx number
---@param vy number
---@param vz number
---@param forward vector3
---@param frameTime number
---@param now integer
---@param driver carfootball.LocalDriver
---@param spec table
---@return number vx, number vy, number vz
local function applyBoost(vehicle, vx, vy, vz, forward, frameTime, now, driver, spec)
    local boost = driver.boost
    local cooling = now < driver.boostCooldownUntil
    local boosting = not cooling and boost > 0 and IsDisabledControlPressed(0, INPUT_VEH_ATTACK)
    if rocketVehicle ~= vehicle then
        rocketVehicle = vehicle
        hasRocket = GetHasRocketBoost(vehicle)
    end
    local rocket = hasRocket
    if rocket then
        SetVehicleRocketBoostPercentage(vehicle, 100.0)
        if boosting ~= IsVehicleRocketBoostActive(vehicle) then
            SetVehicleRocketBoostActive(vehicle, boosting)
        end
    end
    setBoostFlames(vehicle, boosting and not rocket, spec.boostSteam)
    setJumpBeams(vehicle, spec.jumpBeams == true and now < driver.beamsUntil)
    setBoostSound(vehicle, boosting and not rocket)

    if not boosting then
        if not cooling then
            local regen = boost + BOOST.regen * frameTime
            driver.boost = regen < BOOST.max and regen or BOOST.max
        end
        return vx, vy, vz
    end

    boost = boost - BOOST.drain * frameTime
    if boost < 0 then boost = 0 end
    driver.boost = boost
    if boost == 0 then
        driver.boostCooldownUntil = now + BOOST.cooldown * 1000
        lib.sounds.play('back')
    end
    if rocket then
        return vx, vy, vz
    end
    local fx, fy, fz = forward.x, forward.y, forward.z
    if vx * fx + vy * fy + vz * fz < BOOST.maxSpeed then
        local push = BOOST.acceleration * frameTime
        vx, vy, vz = vx + fx * push, vy + fy * push, vz + fz * push
        SetEntityVelocity(vehicle, vx, vy, vz)
    end
    return vx, vy, vz
end

---@param driver carfootball.LocalDriver
---@param vehicleIndex integer
function vehicleControls.update(driver, vehicleIndex)
    DisableControlAction(0, INPUT_VEH_EXIT, true)
    DisableControlAction(0, INPUT_VEH_ATTACK, true)
    DisableControlAction(0, INPUT_VEH_ATTACK2, true)
    DisableControlAction(0, INPUT_VEH_HORN, true)
    DisableControlAction(0, INPUT_VEH_AIM, true)
    DisableControlAction(0, INPUT_VEH_ROCKET_BOOST, true)
    DisableControlAction(0, INPUT_SPRINT, true)

    local ped = PlayerPedId()
    local vehicle = GetVehiclePedIsIn(ped, false)
    if vehicle == 0 or not DoesEntityExist(vehicle) or not IsEntityAVehicle(vehicle) or IsEntityDead(ped) then
        vehicleControls.reset()
        effects.stopAll()
        aerial.stop()
        aerial.clearDoubleJump()
        return
    end

    if tunedVehicle ~= vehicle and NetworkHasControlOfEntity(vehicle) then
        tunedVehicle = vehicle
        SetEntityInvincible(vehicle, true)
        applyVehicleTuning(vehicle, vehicleIndex)
    end

    if not lib.cache.spawned then
        DisableControlAction(0, INPUT_VEH_ACCELERATE, true)
        DisableControlAction(0, INPUT_VEH_BRAKE, true)
        DisableControlAction(0, INPUT_VEH_HANDBRAKE, true)
        setBoostFlames(vehicle, false)
        setJumpBeams(0, false)
        setBoostSound(0, false)
        if GetHasRocketBoost(vehicle) and IsVehicleRocketBoostActive(vehicle) then
            SetVehicleRocketBoostActive(vehicle, false)
        end
        return
    end

    local frameTime = GetFrameTime()
    updateAerial(vehicle, frameTime)
    local velocity = GetEntityVelocity(vehicle)
    local forward = GetEntityForwardVector(vehicle)
    local vx, vy, vz = applyGrip(vehicle, velocity.x, velocity.y, velocity.z, forward.x, forward.y, frameTime)

    if IsDisabledControlJustPressed(0, INPUT_VEH_AIM) then
        local current = vec3(vx, vy, vz)
        local jumped = aerial.jump(vehicle, current, driver)
        if jumped ~= current then
            vx, vy, vz = jumped.x, jumped.y, jumped.z
            SetEntityVelocity(vehicle, vx, vy, vz)
        end
    end

    vx, vy, vz = applyBoost(vehicle, vx, vy, vz, forward, frameTime, GetGameTimer(), driver, VEHICLES[vehicleIndex])
    bounceOffWalls(vehicle, CAR_WALL_MARGIN, 0.0, vx, vy, vz)
end

function vehicleControls.reset()
    tunedVehicle = nil
    rocketVehicle = nil
end

return vehicleControls
