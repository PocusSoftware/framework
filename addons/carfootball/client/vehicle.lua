local config = require('addons.carfootball.config.shared')
local state = require('addons.carfootball.client.state')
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
local CAR_WALL_MARGIN <const> = 1.5 ---@type number metres a car's middle stays inside the invisible walls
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
local MOD_TURBO <const> = 18
local MOD_XENON <const> = 22

---@type integer? the own car, once tuned
local tunedVehicle

local vehicleControls = {}

---@param vehicle integer
local function applyVehicleTuning(vehicle)
    SetVehicleFixed(vehicle)
    SetVehicleCanBeVisiblyDamaged(vehicle, false)
    SetVehicleCanDeformWheels(vehicle, false)
    SetVehicleCanBreak(vehicle, false)
    SetVehicleTyresCanBurst(vehicle, false)
    SetVehicleStrong(vehicle, true)

    for name, value in pairs(VEHICLES[state.vehicleIndex].handling or {}) do
        SetVehicleHandlingFloat(vehicle, 'CHandlingData', name, value + 0.0)
    end

    SetVehicleModKit(vehicle, 0)
    for _, modType in ipairs(FIELD.tuning) do
        local count = GetNumVehicleMods(vehicle, modType)
        if count > 0 then
            SetVehicleMod(vehicle, modType, count - 1, false)
        end
    end
    ToggleVehicleMod(vehicle, MOD_TURBO, true)
    ToggleVehicleMod(vehicle, MOD_XENON, true)
end

---@param vehicle integer
---@param velocity vector3
---@param frameTime number
---@return vector3
local function applyGrip(vehicle, velocity, frameTime)
    if not IsVehicleOnAllWheels(vehicle) then
        return velocity
    end

    local sliding = IsDisabledControlPressed(0, INPUT_SPRINT)
    local _, right = GetEntityMatrix(vehicle)
    local sideways = dot(velocity.xy, right.xy)
    velocity = velocity - vec3(right.x, right.y, 0.0) * (sideways * math.min((sliding and SLIDE.grip or FIELD.grip) * frameTime, 1.0))
    SetEntityVelocity(vehicle, velocity.x, velocity.y, velocity.z)

    if not sliding then
        return velocity
    end

    local steer = GetDisabledControlNormal(0, INPUT_VEH_MOVE_LR)
    local speed = #velocity.xy
    if math.abs(steer) > STEER_DEADZONE and speed >= SLIDE.minSpeed then
        local turn = SLIDE.turnRate * math.min(speed / SLIDE.fullSpeed, 1.0)
        SetEntityAngularVelocity(vehicle, 0.0, 0.0, -steer * turn)
    end
    return velocity
end

---@param vehicle integer
---@param velocity vector3
---@param frameTime number
local function applyBoost(vehicle, velocity, frameTime)
    local boost = state.boost
    local cooling = GetGameTimer() < state.boostCooldownUntil
    local boosting = not cooling and IsDisabledControlPressed(0, INPUT_VEH_ATTACK) and boost > 0
    local rocket = GetHasRocketBoost(vehicle)
    if rocket then
        SetVehicleRocketBoostPercentage(vehicle, 100.0)
        if boosting ~= IsVehicleRocketBoostActive(vehicle) then
            SetVehicleRocketBoostActive(vehicle, boosting)
        end
    end
    setBoostFlames(vehicle, boosting and not rocket)
    setJumpBeams(vehicle, VEHICLES[state.vehicleIndex].jumpBeams == true and GetGameTimer() < state.beamsUntil)
    setBoostSound(vehicle, boosting and not rocket)

    if not boosting then
        if not cooling then
            state.boost = math.min(boost + BOOST.regen * frameTime, BOOST.max)
        end
        return
    end

    boost = math.max(boost - BOOST.drain * frameTime, 0)
    state.boost = boost
    if boost == 0 then
        state.boostCooldownUntil = GetGameTimer() + BOOST.cooldown * 1000
        lib.sounds.play('back')
    end
    local forward = GetEntityForwardVector(vehicle)
    if not rocket and dot(velocity, forward) < BOOST.maxSpeed then
        velocity = velocity + forward * (BOOST.acceleration * frameTime)
        SetEntityVelocity(vehicle, velocity.x, velocity.y, velocity.z)
    end
end

function vehicleControls.update()
    DisableControlAction(0, INPUT_VEH_EXIT, true)
    DisableControlAction(0, INPUT_VEH_ATTACK, true)
    DisableControlAction(0, INPUT_VEH_ATTACK2, true)
    DisableControlAction(0, INPUT_VEH_HORN, true)
    DisableControlAction(0, INPUT_VEH_AIM, true)
    DisableControlAction(0, INPUT_VEH_ROCKET_BOOST, true)
    DisableControlAction(0, INPUT_SPRINT, true)

    local vehicle = GetVehiclePedIsIn(lib.cache.ped, false)
    if vehicle == 0 or IsEntityDead(lib.cache.ped) then
        effects.stopAll()
        aerial.stop()
        return
    end
    SetEntityInvincible(vehicle, true)

    if tunedVehicle ~= vehicle and NetworkHasControlOfEntity(vehicle) then
        tunedVehicle = vehicle
        applyVehicleTuning(vehicle)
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
    local velocity = applyGrip(vehicle, GetEntityVelocity(vehicle), frameTime)

    if IsDisabledControlJustPressed(0, INPUT_VEH_AIM) then
        local jumped = aerial.jump(vehicle, velocity)
        if jumped ~= velocity then
            velocity = jumped
            SetEntityVelocity(vehicle, velocity.x, velocity.y, velocity.z)
        end
    end

    applyBoost(vehicle, velocity, frameTime)
    bounceOffWalls(vehicle, CAR_WALL_MARGIN, 0.0)
end

function vehicleControls.reset()
    tunedVehicle = nil
end

return vehicleControls
