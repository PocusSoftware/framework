local config = require('addons.carfootball.config.shared')

local FIELD <const> = config.CarFootball
local UPRIGHT <const> = FIELD.upright
local BEAM_TIME <const> = FIELD.beamTime * 1000

local INPUT_VEH_MOVE_LR <const> = 59
local INPUT_VEH_ACCELERATE <const> = 71
local INPUT_VEH_BRAKE <const> = 72
local INPUT_SPRINT <const> = 21
---@type integer[]
local AIR_CONTROLS <const> = { 59, 60, 61, 62, 63, 64, 71, 72 }

local DODGE_DEADZONE <const> = 0.3
local STEER_DEADZONE <const> = 0.1
local JUMP_DEBOUNCE <const> = 120 ---@type integer
local DOUBLE_JUMP_WINDOW <const> = FIELD.doubleJumpWindow * 1000
local RIGHTING_MAX_FALL <const> = 1.5 ---@type number
local RIGHTING_UP <const> = 0.95 ---@type number
local RIGHTING_MAX_TIME <const> = 1.5 ---@type number
local WHEEL_CONTACT <const> = 0.001 ---@type number
local AIR_DELAY <const> = 50 ---@type integer

---@type number
local MAX_SPIN <const> = FIELD.maxSpin or 5.5
local SPIN_STOP <const> = 0.3 ---@type number
local AIR_ACCEL <const> = { pitch = 12.0, roll = 36.0, yaw = 9.0 } ---@type table<string, number>
local AIR_DAMP <const> = { pitch = 2.8, roll = 4.0, yaw = 1.9 } ---@type table<string, number>
local FLIP_TIME <const> = FIELD.flipTime or 0.65 ---@type number
local FLIP_ANGLE <const> = FIELD.flipAngle or (math.pi * 2)
local FLIP_RATE <const> = FLIP_ANGLE / FLIP_TIME
local FLIP_MAX_TIME <const> = FLIP_TIME * 2.5
local FLIP_GRACE <const> = 0.2 ---@type number
local FLIP_CANCEL_INPUT <const> = 0.5
local FLIP_MIN_REST <const> = 0.2 ---@type number
local FLIP_DONE_ANGLE <const> = 0.05 ---@type number
local FLIP_EASE <const> = 8.0 ---@type number

---@type boolean
local grounded = true
---@type boolean
local airborne = false
---@type number?
local offGroundSince
---@type number
local jumpedAt = 0
---@type boolean
local canDoubleJump = false
---@type boolean
local righting = false
---@type number
local rightingElapsed = 0.0
---@type vector3?
local airSpin
---@type boolean
local flipping = false
---@type vector3?
local flipAxis
---@type vector3?
local flipRight
---@type vector3?
local flipUp
---@type number
local flipPitch = 0.0
---@type number
local flipElapsed = 0.0
---@type number
local flipTarget = 0.0
---@type number
local flipDone = 0.0
---@type number
local flipLastAngle = 0.0

local aerial = {}

---@param vehicle integer
---@param spin vector3 world space
local function setAngularVelocity(vehicle, spin)
    SetEntityAngularVelocity(vehicle, spin.x, spin.y, spin.z)
end

---@param vehicle integer
---@return boolean
local function isCapsized(vehicle)
    local _, _, up = GetEntityMatrix(vehicle)
    return up.z < UPRIGHT.threshold and GetEntityHeightAboveGround(vehicle) < UPRIGHT.groundHeight
end

---@param vehicle integer
local function updateGroundContact(vehicle)
    local touching = false
    for i = 0, GetVehicleNumberOfWheels(vehicle) - 1 do
        if GetVehicleWheelSuspensionCompression(vehicle, i) > WHEEL_CONTACT then
            touching = true
            break
        end
    end

    grounded = touching
    if touching then
        offGroundSince, airborne = nil, false
        return
    end
    offGroundSince = offGroundSince or GetGameTimer()
    airborne = GetGameTimer() - offGroundSince >= AIR_DELAY
end

---@param vehicle integer
---@param frameTime number
local function updateRighting(vehicle, frameTime)
    local forward, right, up = GetEntityMatrix(vehicle)
    rightingElapsed += frameTime
    if up.z >= RIGHTING_UP or rightingElapsed > RIGHTING_MAX_TIME then
        righting = false
        airSpin = vec3(0.0, 0.0, 0.0)
        setAngularVelocity(vehicle, airSpin)
        return
    end

    local rate = UPRIGHT.spin * math.min(1.0, math.max((RIGHTING_UP - up.z) * 3.0, 0.3))
    setAngularVelocity(vehicle, forward * ((right.z >= 0 and 1 or -1) * rate))
end

---@param vehicle integer
---@param frameTime number
local function updateFlip(vehicle, frameTime)
    if righting then
        updateRighting(vehicle, frameTime)
        return
    end
    if not flipping then return end

    local axis, startUp, dodgeRight = flipAxis, flipUp, flipRight
    if axis == nil or startUp == nil or dodgeRight == nil then
        flipping = false
        return
    end

    flipElapsed += frameTime
    if flipElapsed > FLIP_MAX_TIME or (flipElapsed > FLIP_GRACE and grounded) then
        flipping, flipAxis, airSpin = false, nil, nil
        return
    end

    if flipPitch ~= 0.0 then
        local pitchIn = GetDisabledControlNormal(0, INPUT_VEH_BRAKE) - GetDisabledControlNormal(0, INPUT_VEH_ACCELERATE)
        if pitchIn * flipPitch < -FLIP_CANCEL_INPUT then
            local rest = axis - dodgeRight * dot(axis, dodgeRight)
            flipPitch = 0.0
            if #rest < FLIP_MIN_REST then
                flipTarget = flipDone
            else
                axis = norm(rest)
                flipAxis = axis
                flipTarget -= flipDone
                flipDone, flipLastAngle = 0.0, 0.0
                local _, _, up = GetEntityMatrix(vehicle)
                startUp, flipUp = up, up
            end
        end
    end

    local _, _, up = GetEntityMatrix(vehicle)
    local angle = math.atan(dot(cross(startUp, up), axis), dot(startUp, up))
    local delta = angle - flipLastAngle
    if delta > math.pi then delta -= math.pi * 2 elseif delta < -math.pi then delta += math.pi * 2 end
    flipDone += delta
    flipLastAngle = angle

    local left = flipTarget - flipDone
    if left <= FLIP_DONE_ANGLE then
        flipping, flipAxis, airSpin = false, nil, vec3(0.0, 0.0, 0.0)
        setAngularVelocity(vehicle, airSpin)
        return
    end

    setAngularVelocity(vehicle, axis * math.min(FLIP_RATE, math.max(left * FLIP_EASE, 1.0)))
end

---@param vehicle integer
---@param frameTime number
local function applyAirControl(vehicle, frameTime)
    if flipping or righting then return end
    if not airborne or HasEntityCollidedWithAnything(vehicle) then
        airSpin = nil
        return
    end

    local side = GetDisabledControlNormal(0, INPUT_VEH_MOVE_LR)
    local ahead = GetDisabledControlNormal(0, INPUT_VEH_ACCELERATE) - GetDisabledControlNormal(0, INPUT_VEH_BRAKE)
    if math.abs(side) < STEER_DEADZONE then side = 0.0 end
    if math.abs(ahead) < STEER_DEADZONE then ahead = 0.0 end

    local rolling = IsDisabledControlPressed(0, INPUT_SPRINT)
    local pitchIn = -ahead
    local rollIn = rolling and side or 0.0
    local yawIn = rolling and 0.0 or -side

    if airSpin == nil and pitchIn == 0.0 and rollIn == 0.0 and yawIn == 0.0 then return end

    local forward, right, up = GetEntityMatrix(vehicle)
    local spin = airSpin or vec3(0.0, 0.0, 0.0)
    local pitch, roll, yaw = dot(spin, right), dot(spin, forward), dot(spin, up)

    pitch += (AIR_ACCEL.pitch * pitchIn - AIR_DAMP.pitch * pitch * (1.0 - math.abs(pitchIn))) * frameTime
    roll += (AIR_ACCEL.roll * rollIn - AIR_DAMP.roll * roll) * frameTime
    yaw += (AIR_ACCEL.yaw * yawIn - AIR_DAMP.yaw * yaw * (1.0 - math.abs(yawIn))) * frameTime

    spin = right * pitch + forward * roll + up * yaw
    local speed = #spin
    if speed > MAX_SPIN then
        spin = spin * (MAX_SPIN / speed)
    end

    if speed < SPIN_STOP and pitchIn == 0.0 and rollIn == 0.0 and yawIn == 0.0 then
        airSpin = nil
        setAngularVelocity(vehicle, vec3(0.0, 0.0, 0.0))
        return
    end

    airSpin = spin
    setAngularVelocity(vehicle, spin)
end

---@param vehicle integer
---@param frameTime number
function aerial.update(vehicle, frameTime)
    updateGroundContact(vehicle)
    if not grounded then
        for i = 1, #AIR_CONTROLS do
            DisableControlAction(0, AIR_CONTROLS[i], true)
        end
    end

    updateFlip(vehicle, frameTime)
    applyAirControl(vehicle, frameTime)
end

---@param vehicle integer
---@param velocity vector3
---@param driver table
---@return vector3 velocity unchanged when no jump happened
function aerial.jump(vehicle, velocity, driver)
    local now = GetGameTimer()

    if isCapsized(vehicle) and math.abs(velocity.z) < RIGHTING_MAX_FALL then
        flipping, airSpin, righting, rightingElapsed = false, nil, true, 0.0
        lib.sounds.play('hop')
        return vec3(velocity.x, velocity.y, math.max(velocity.z, 0.0) + UPRIGHT.lift)
    end

    if grounded and now - jumpedAt > JUMP_DEBOUNCE then
        jumpedAt, canDoubleJump = now, true
        driver.beamsUntil = now + BEAM_TIME
        lib.sounds.play('hop')
        return vec3(velocity.x, velocity.y, velocity.z + FIELD.jumpVelocity)
    end

    if not canDoubleJump or now - jumpedAt > DOUBLE_JUMP_WINDOW then
        return velocity
    end
    canDoubleJump = false
    driver.beamsUntil = now + BEAM_TIME
    lib.sounds.play('hop')

    local side = GetDisabledControlNormal(0, INPUT_VEH_MOVE_LR)
    local ahead = GetDisabledControlNormal(0, INPUT_VEH_ACCELERATE) - GetDisabledControlNormal(0, INPUT_VEH_BRAKE)
    if math.abs(side) < DODGE_DEADZONE and math.abs(ahead) < DODGE_DEADZONE then
        return vec3(velocity.x, velocity.y, math.max(velocity.z, 0.0) + FIELD.jumpVelocity)
    end

    local forward, right, up = GetEntityMatrix(vehicle)
    local flat = norm(vec3(forward.x * ahead + right.x * side, forward.y * ahead + right.y * side, 0.0))

    flipAxis = norm(right * -ahead + forward * side)
    flipElapsed, flipDone, flipLastAngle, flipTarget = 0.0, 0.0, 0.0, FLIP_ANGLE
    flipUp, flipRight = up, right
    flipPitch = math.abs(ahead) >= DODGE_DEADZONE and -ahead / math.abs(ahead) or 0.0
    flipping, airSpin = true, nil
    setAngularVelocity(vehicle, flipAxis * FLIP_RATE)

    return velocity + flat * FIELD.dodgeVelocity + vec3(0.0, 0.0, FIELD.jumpVelocity / 2)
end

function aerial.stop()
    flipping, righting, airSpin = false, false, nil
end

function aerial.clearDoubleJump()
    canDoubleJump = false
end

return aerial
