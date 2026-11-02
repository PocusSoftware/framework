local config = require('addons.carfootball.shared.config')
local field = require('addons.carfootball.shared.field')
local hud = lib.hud
local ui = lib.ui

-- The mode's own GTA frontend sounds for `ui.sound`, played by the native UI pack.
lib.ui.defineSounds({
    hop = { name = 'Use_Bunnyhop', set = 'DLC_Biker_DL_Sounds' },
    goal = { name = 'Score_Goal', set = 'DLC_AW_BB_Sounds' },
    ballPop = { name = 'Bomb_Ball_Explode', set = 'DLC_AW_BB_Sounds' }, -- TEMP: check in game
    kickoff = { name = 'Period_Start', set = 'DLC_AW_BB_Sounds' },
    periodOver = { name = 'Period_Over', set = 'DLC_AW_BB_Sounds' },
})

local FIELD <const> = config.CarFootball
local TEAMS <const> = FIELD.teams
local TEAM_TITLES <const> = { a = lib.locale('carfootball.teams.a'):upper(), b = lib.locale('carfootball.teams.b'):upper() }
local BOOST <const> = FIELD.boost
local UPRIGHT <const> = FIELD.upright
local SLIDE <const> = FIELD.superslide
local VEHICLES <const> = FIELD.vehicles
local BALL_HASH <const> = math.floor(joaat(FIELD.ball))
local HALF_LENGTH <const> = field.HALF_LENGTH
local HALF_WIDTH <const> = FIELD.fieldWidth / 2
local HALF_GOAL <const> = field.HALF_GOAL
local GOAL_BACK <const> = HALF_LENGTH + FIELD.goalDepth
local BALL_DROP_HEIGHT <const> = 2.0
local WARNING_RGB <const> = { 255, 60, 60 }
local SHARD_DURATION <const> = 4000
local CONTROL_MARGIN <const> = 3.0 ---@type number metres closer than everyone else before taking the ball over
local CLOSEST_INTERVAL <const> = 250 ---@type integer ms between `isClosestToBall` checks
local CAR_WALL_MARGIN <const> = 1.5 ---@type number metres a car's middle stays inside the invisible walls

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
local INPUT_CELLPHONE_LEFT <const> = 174
local INPUT_CELLPHONE_RIGHT <const> = 175
local INPUT_VEH_ROCKET_BOOST <const> = 351
---@type integer[] controls the game turns an airborne car with, against the script's own air control
local AIR_CONTROLS <const> = { 59, 60, 61, 62, 63, 64, 71, 72 }
local FLAG_FLY_THROUGH_WINDSCREEN <const> = 32
local MOD_TURBO <const> = 18
local MOD_XENON <const> = 22

local MAX_EXHAUSTS <const> = 16
local FLAMES_OFFSET <const> = vec3(0.0, -2.3, 0.2) ---@type vector3 behind a car without exhaust bones
local WHEEL_BONES <const> = { 'wheel_lf', 'wheel_rf', 'wheel_lr', 'wheel_rr' }
local BEAM_OFFSETS <const> = { vec3(-0.8, 1.3, -0.4), vec3(0.8, 1.3, -0.4), vec3(-0.8, -1.3, -0.4), vec3(0.8, -1.3, -0.4) }
local BEAM_DROP <const> = vec3(0.0, 0.0, -0.2) ---@type vector3 below the wheel bone
local BEAM_ROTATION <const> = vec3(180.0, 0.0, 0.0) ---@type vector3 the steam jet points up by default
local BEAM_TIME <const> = FIELD.beamTime * 1000

local DODGE_DEADZONE <const> = 0.3
local STEER_DEADZONE <const> = 0.1
local JUMP_DEBOUNCE <const> = 120 ---@type integer ms between two jumps off the ground
local DOUBLE_JUMP_WINDOW <const> = FIELD.doubleJumpWindow * 1000
local RIGHTING_MAX_FALL <const> = 1.5 ---@type number m/s, a capsized car falling faster can still double jump
local RIGHTING_UP <const> = 0.95 ---@type number up.z at which a righted car counts as upright
local RIGHTING_MAX_TIME <const> = 1.5 ---@type number s
local WHEEL_CONTACT <const> = 0.001 ---@type number suspension compression that counts as touching
local AIR_DELAY <const> = 50 ---@type integer ms with no wheel down before the air control takes over

---@type number rad/s, Car football's spin cap
local MAX_SPIN <const> = FIELD.maxSpin or 5.5
local SPIN_STOP <const> = 0.3 ---@type number rad/s below which an idle spin is let go
local AIR_ACCEL <const> = { pitch = 12.0, roll = 36.0, yaw = 9.0 } ---@type table<string, number> rad/s^2 per full input
local AIR_DAMP <const> = { pitch = 2.8, roll = 4.0, yaw = 1.9 } ---@type table<string, number> damping per second
local FLIP_TIME <const> = FIELD.flipTime or 0.65 ---@type number s a dodge torques the car
local FLIP_ANGLE <const> = FIELD.flipAngle or (math.pi * 2)
local FLIP_RATE <const> = FLIP_ANGLE / FLIP_TIME
local FLIP_MAX_TIME <const> = FLIP_TIME * 2.5
local FLIP_GRACE <const> = 0.2 ---@type number s after the dodge before touching the ground ends it
local FLIP_CANCEL_INPUT <const> = 0.5
local FLIP_MIN_REST <const> = 0.2 ---@type number axis length left after a cancel worth turning on
local FLIP_DONE_ANGLE <const> = 0.05 ---@type number rad
local FLIP_EASE <const> = 8.0 ---@type number rad/s per radian left

---@type boolean
local inGame = false
---@type boolean
local running = false
---@type boolean
local overtime = false
---@type number? game timer when time runs out, nil while the clock is stopped
local endsAt
---@type number? ms left on the stopped clock
local stoppedTime
---@type integer?
local ballNetId
---@type table<string, integer>
local scores = { a = 0, b = 0 }
---@type number
local boost = BOOST.max
---@type number game timer until which an emptied boost waits before it refills
local boostCooldownUntil = 0
---@type integer? the ball entity this client last set up after taking it over
local controlledBall
---@type number metres from the ball's middle to its surface
local ballRadius = 0.0
---@type number game timer of the next `isClosestToBall` check
local nextClosestCheck = 0
---@type integer index into `CarFootball.vehicles` the game plays with
local vehicleIndex = 1
---@type integer? the own car, once tuned
local tunedVehicle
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
---@type number game timer when the jump's steam beams end
local beamsUntil = 0

---@type boolean any wheel on the ground
local grounded = true
---@type boolean no wheel on the ground for `AIR_DELAY`
local airborne = false
---@type number? game timer since no wheel touched
local offGroundSince
---@type number game timer of the last jump off the ground
local jumpedAt = 0
---@type boolean
local canDoubleJump = false
---@type boolean a capsized car's jump is rolling it back onto its wheels
local righting = false
---@type number s
local rightingElapsed = 0.0
---@type vector3? the car's spin in world space while the script steers it in the air. The game's own spin is never read back, its axes are not the ones `SetEntityAngularVelocity` takes.
local airSpin
---@type boolean a dodge is still turning the car
local flipping = false
---@type vector3? world axis of the running flip
local flipAxis
---@type vector3? the car's right vector at the dodge, the axis a cancel takes out
local flipRight
---@type vector3? the car's up at the start of the flip, or of the part left after a cancel
local flipUp
---@type number -1 front flip, 1 back flip, 0 no pitch
local flipPitch = 0.0
---@type number s
local flipElapsed = 0.0
---@type number rad the flip has to turn from `flipUp`
local flipTarget = 0.0
---@type number rad turned so far
local flipDone = 0.0
---@type number rad measured last frame, to unwrap the angle
local flipLastAngle = 0.0

---@type InstructionalButton[]?
local driveButtons
---@type InstructionalButton[]?
local pickButtons
---@type table<string, string> locale key -> its text
local hudTitles = {}
---@type table<integer, string> boost percent -> its timer bar text
local boostTexts = {}
---@type table<integer, string> score -> its timer bar text
local scoreTexts = {}

---@param effects integer[]
local function stopEffects(effects)
    for i = 1, #effects do
        ui.stopEffect(effects[i])
    end
end

--- The game's own boost sound on the car while it boosts.
---@param vehicle integer 0 stops it on whatever car it played on
---@param active boolean
local function setBoostSound(vehicle, active)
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

--- Nitrous flames out of the exhausts while the car boosts, or the car's own `boostSteam`.
--- Attached at each exhaust's offset, the effect does not show attached to the bones.
---@param vehicle integer
---@param active boolean
local function setBoostFlames(vehicle, active)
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
        local burst = VEHICLES[vehicleIndex].boostSteam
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

--- Four steam beams shooting down out of the wheels after a jump.
---@param vehicle integer
---@param active boolean
local function setJumpBeams(vehicle, active)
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

local function stopVehicleEffects()
    setBoostFlames(0, false)
    setJumpBeams(0, false)
    setBoostSound(0, false)
end

local function resetMatch()
    inGame, running, overtime, endsAt, stoppedTime, ballNetId, scores, boost, controlledBall = false, false, false, nil, nil, nil, { a = 0, b = 0 }, BOOST.max, nil
    vehicleIndex, tunedVehicle, canDoubleJump, flipping, righting, airSpin, boostCooldownUntil = 1, nil, false, false, false, nil, 0
    stopVehicleEffects()
    SetPedConfigFlag(lib.cache.ped, FLAG_FLY_THROUGH_WINDSCREEN, true)
end

--- The seatbelt, a new ped or car or a respawn clears the flag, so it is set again then.
local function lockSeatbelt()
    if inGame then
        SetPedConfigFlag(lib.cache.ped, FLAG_FLY_THROUGH_WINDSCREEN, false)
    end
end

lib.onCache('ped', lockSeatbelt)
lib.onCache('vehicle', lockSeatbelt)
lib.onCache('spawned', lockSeatbelt)

---@param team string
---@return string
local function getTeamLabel(team)
    return TEAMS[team] and lib.locale('carfootball.teams.' .. team) or team
end

---@return integer? ball entity, nil while it is not in play or not in scope yet
local function getBall()
    if ballNetId == nil or not NetworkDoesEntityExistWithNetworkId(ballNetId) then
        return nil
    end

    local ball = NetworkGetEntityFromNetworkId(ballNetId)
    return ball ~= 0 and ball or nil
end

--- Whether this player is closer to the ball than every other player by `CONTROL_MARGIN`.
---@param ball integer
---@return boolean
local function isClosestToBall(ball)
    local ballCoords = GetEntityCoords(ball)
    local own = #(GetEntityCoords(lib.cache.ped) - ballCoords)
    local me = lib.cache.playerId

    for _, player in ipairs(GetActivePlayers()) do
        if player ~= me and #(GetEntityCoords(GetPlayerPed(player)) - ballCoords) < own + CONTROL_MARGIN then
            return false
        end
    end
    return true
end

--- Keeps an entity inside the invisible side and end walls, at any height. The goal mouths stay open.
---@param entity integer
---@param margin number metres the entity's middle stays inside the walls
---@param bounce number share of the speed into a wall it bounces back with, 0 stops it
local function bounceOffWalls(entity, margin, bounce)
    local along, side, height = field.toField(GetEntityCoords(entity))
    local velocity = GetEntityVelocity(entity)
    local forward, right = field.FORWARD, field.RIGHT
    local va, vs = dot(velocity.xy, forward), dot(velocity.xy, right)
    local bounced = false

    if math.abs(side) > HALF_WIDTH - margin and vs * side > 0 then
        vs, bounced = -vs * bounce, true
    end

    local inGoalMouth = math.abs(side) < HALF_GOAL and height < FIELD.goalHeight
    local pastLine = math.abs(along) > (inGoalMouth and GOAL_BACK or HALF_LENGTH) - margin
    if pastLine and va * along > 0 then
        va, bounced = -va * bounce, true
    end

    if bounced then
        local flat = forward * va + right * vs
        SetEntityVelocity(entity, flat.x, flat.y, velocity.z)
    end
end

--- The closest player simulates the ball so their hits feel right. Taking it over also wakes up
--- its physics, a ball the server created starts without. The side fences have no collision.
local function updateBallOwnership()
    local ball = getBall()
    if ball == nil then
        controlledBall = nil
        return
    end

    if not NetworkHasControlOfEntity(ball) then
        controlledBall = nil
        local now = GetGameTimer()
        if now < nextClosestCheck then return end
        nextClosestCheck = now + CLOSEST_INTERVAL
        if isClosestToBall(ball) then
            NetworkRequestControlOfEntity(ball)
        end
        return
    end

    if controlledBall ~= ball then
        controlledBall = ball
        FreezeEntityPosition(ball, false)
        SetEntityDynamic(ball, true)
        if FIELD.ballMass then
            SetObjectPhysicsParams(ball, FIELD.ballMass, -1.0, -1.0, -1.0, -1.0, -1.0, -1.0, -1.0, -1.0, -1.0, -1.0)
        end
        ActivatePhysics(ball)
        local _, size = GetModelDimensions(BALL_HASH)
        ballRadius = size.x
    end

    bounceOffWalls(ball, ballRadius, 1.0)
end

--- Maxes out the mods in `CarFootball.tuning` plus turbo and xenons, applies the car's handling
--- overrides and keeps it from taking any damage.
---@param vehicle integer
local function applyVehicleTuning(vehicle)
    SetVehicleFixed(vehicle)
    SetVehicleCanBeVisiblyDamaged(vehicle, false)
    SetVehicleCanDeformWheels(vehicle, false)
    SetVehicleCanBreak(vehicle, false)
    SetVehicleTyresCanBurst(vehicle, false)
    SetVehicleStrong(vehicle, true)

    for name, value in pairs(VEHICLES[vehicleIndex].handling or {}) do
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
---@param spin vector3 world space
local function setAngularVelocity(vehicle, spin)
    SetEntityAngularVelocity(vehicle, spin.x, spin.y, spin.z)
end

--- Whether the car lies on its roof or side close to the ground.
---@param vehicle integer
---@return boolean
local function isCapsized(vehicle)
    local _, _, up = GetEntityMatrix(vehicle)
    return up.z < UPRIGHT.threshold and GetEntityHeightAboveGround(vehicle) < UPRIGHT.groundHeight
end

--- Like car football, a car with any wheel down is on the ground: no air control, it can jump.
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

--- Jump off the ground, then a second jump in the air. With a direction held the second one is
--- a dodge that flips the car that way (see `updateFlip`). A capsized car's jump rights it.
---@param vehicle integer
---@param velocity vector3
---@return vector3
local function handleJump(vehicle, velocity)
    local now = GetGameTimer()

    if isCapsized(vehicle) and math.abs(velocity.z) < RIGHTING_MAX_FALL then
        flipping, airSpin, righting, rightingElapsed = false, nil, true, 0.0
        ui.sound('hop')
        return vec3(velocity.x, velocity.y, math.max(velocity.z, 0.0) + UPRIGHT.lift)
    end

    if grounded and now - jumpedAt > JUMP_DEBOUNCE then
        jumpedAt, canDoubleJump = now, true
        beamsUntil = now + BEAM_TIME
        ui.sound('hop')
        return vec3(velocity.x, velocity.y, velocity.z + FIELD.jumpVelocity)
    end

    if not canDoubleJump or now - jumpedAt > DOUBLE_JUMP_WINDOW then
        return velocity
    end
    canDoubleJump = false
    beamsUntil = now + BEAM_TIME
    ui.sound('hop')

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

--- Rolls a capsized car back onto its wheels after its jump, slowing as it gets upright.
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

--- Turns the car around the dodge's axis until it really turned `flipTarget`, measured on the car
--- so the game's damping can't leave it short. Touching the ground ends it, a ball hit does not.
--- Pitching against the dodge cancels its pitch part and keeps any roll.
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

--- Car football's air control with every wheel off the ground: W/S pitch, A/D yaw, or roll
--- with shift held. A held pitch or yaw axis is not damped, roll always is. A hit hands the spin
--- back to the game's physics.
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

--- Cancels sideways sliding on the ground. With shift held it superslides: less grip and a
--- sharper turn-in.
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
        setAngularVelocity(vehicle, vec3(0.0, 0.0, -steer * turn))
    end
    return velocity
end

--- Boost drains the meter and pushes the car forward. A car with its own rocket (Rocket Voltic)
--- fires it instead, its charge kept full so the meter decides.
---@param vehicle integer
---@param velocity vector3
---@param frameTime number
local function applyBoost(vehicle, velocity, frameTime)
    local cooling = GetGameTimer() < boostCooldownUntil
    local boosting = not cooling and IsDisabledControlPressed(0, INPUT_VEH_ATTACK) and boost > 0
    local rocket = GetHasRocketBoost(vehicle)
    if rocket then
        SetVehicleRocketBoostPercentage(vehicle, 100.0)
        if boosting ~= IsVehicleRocketBoostActive(vehicle) then
            SetVehicleRocketBoostActive(vehicle, boosting)
        end
    end
    setBoostFlames(vehicle, boosting and not rocket)
    setJumpBeams(vehicle, VEHICLES[vehicleIndex].jumpBeams == true and GetGameTimer() < beamsUntil)
    setBoostSound(vehicle, boosting and not rocket)

    if not boosting then
        if not cooling then
            boost = math.min(boost + BOOST.regen * frameTime, BOOST.max)
        end
        return
    end

    boost = math.max(boost - BOOST.drain * frameTime, 0)
    if boost == 0 then
        boostCooldownUntil = GetGameTimer() + BOOST.cooldown * 1000
        ui.sound('back')
    end
    local forward = GetEntityForwardVector(vehicle)
    if not rocket and dot(velocity, forward) < BOOST.maxSpeed then
        velocity = velocity + forward * (BOOST.acceleration * frameTime)
        SetEntityVelocity(vehicle, velocity.x, velocity.y, velocity.z)
    end
end

--- Blocks leaving the car and the inputs the mode takes over, tunes the own car and runs jumps,
--- flips, air control, grip and boost. Until the spawn freeze ends only the blocks run.
local function updateVehicleControls()
    DisableControlAction(0, INPUT_VEH_EXIT, true)
    DisableControlAction(0, INPUT_VEH_ATTACK, true)
    DisableControlAction(0, INPUT_VEH_ATTACK2, true)
    DisableControlAction(0, INPUT_VEH_HORN, true)
    DisableControlAction(0, INPUT_VEH_AIM, true)
    DisableControlAction(0, INPUT_VEH_ROCKET_BOOST, true)
    DisableControlAction(0, INPUT_SPRINT, true)

    local ped = lib.cache.ped
    local vehicle = GetVehiclePedIsIn(ped, false)
    if vehicle == 0 or IsEntityDead(ped) then
        stopVehicleEffects()
        flipping, righting, airSpin = false, false, nil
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

    updateGroundContact(vehicle)
    if not grounded then
        for i = 1, #AIR_CONTROLS do
            DisableControlAction(0, AIR_CONTROLS[i], true)
        end
    end

    local frameTime = GetFrameTime()
    updateFlip(vehicle, frameTime)
    applyAirControl(vehicle, frameTime)
    local velocity = applyGrip(vehicle, GetEntityVelocity(vehicle), frameTime)

    if IsDisabledControlJustPressed(0, INPUT_VEH_AIM) then
        local jumped = handleJump(vehicle, velocity)
        if jumped ~= velocity then
            velocity = jumped
            SetEntityVelocity(vehicle, velocity.x, velocity.y, velocity.z)
        end
    end

    applyBoost(vehicle, velocity, frameTime)
    bounceOffWalls(vehicle, CAR_WALL_MARGIN, 0.0)
end

---@param key string
---@return string
local function getHudTitle(key)
    local title = hudTitles[key]
    if title == nil then
        title = lib.locale(key)
        hudTitles[key] = title
    end
    return title
end

---@return string
local function getBoostText()
    local percent = math.floor(boost / BOOST.max * 100)
    local text = boostTexts[percent]
    if text == nil then
        text = ('%d%%'):format(percent)
        boostTexts[percent] = text
    end
    return text
end

---@param score integer?
---@return string
local function getScoreText(score)
    score = score or 0
    local text = scoreTexts[score]
    if text == nil then
        text = tostring(score)
        scoreTexts[score] = text
    end
    return text
end

--- GTA Online style timer bars: time or overtime at the bottom, boost, then both scores.
local function drawMatchHud()
    if overtime then
        ui.timerBar(1, getHudTitle('carfootball.hud_overtime'), '', WARNING_RGB)
    else
        local left = endsAt and endsAt - GetGameTimer() or stoppedTime
        ui.timerBar(1, getHudTitle('carfootball.hud_time'), left and hud.formatTime(left) or '--:--')
        if endsAt then
            ui.timerWarning('carfootball', endsAt - GetGameTimer())
        end
    end

    local cooldownLeft = boostCooldownUntil - GetGameTimer()
    if cooldownLeft > 0 then
        ui.timerBar(2, getHudTitle('carfootball.hud_boost_cooldown'), hud.formatTime(cooldownLeft), WARNING_RGB)
    else
        ui.timerBar(2, getHudTitle('carfootball.hud_boost'), getBoostText())
    end
    ui.timerBar(3, TEAM_TITLES.b, getScoreText(scores.b), TEAMS.b.rgb)
    ui.timerBar(4, TEAM_TITLES.a, getScoreText(scores.a), TEAMS.a.rgb)

    driveButtons = driveButtons or {
        { control = INPUT_VEH_ATTACK, label = lib.locale('carfootball.button_boost') },
        { control = INPUT_VEH_AIM, label = lib.locale('carfootball.button_jump') },
        { control = INPUT_SPRINT, label = lib.locale('carfootball.button_slide') },
    }
    ui.instructional(driveButtons)
end

--- In the lobby, left and right pick the car everyone plays with.
local function drawVehicleSelection()
    if lib.cache.game?.state ~= 'lobby' then return end

    local step = IsControlJustPressed(0, INPUT_CELLPHONE_RIGHT) and 1 or IsControlJustPressed(0, INPUT_CELLPHONE_LEFT) and -1 or 0
    if step ~= 0 then
        ui.sound('navLeftRight')
        lib.emitServer(lib.SERVER_EVENT.ROCKET_VEHICLE_PICKED, { index = (vehicleIndex - 1 + step) % #VEHICLES + 1 })
    end

    ui.timerBar(2, getHudTitle('carfootball.hud_vehicle'), VEHICLES[vehicleIndex].label)
    pickButtons = pickButtons or {
        { control = INPUT_CELLPHONE_LEFT, label = '' },
        { control = INPUT_CELLPHONE_RIGHT, label = lib.locale('carfootball.button_vehicle') },
    }
    ui.instructional(pickButtons)
end

lib.onCache('spawned', function(spawned)
    if spawned and inGame then
        boost, canDoubleJump, boostCooldownUntil = BOOST.max, false, 0
    end
end)

-- The loop further down, it only runs while the mode does.
local startLoop

lib.onClient(lib.CLIENT_EVENT.ROCKET_STATE, function(payload)
    if payload.scores == nil then
        resetMatch()
        return
    end

    if payload.ball and payload.ball ~= ballNetId and not IsModelInCdimage(BALL_HASH) then
        print(('carfootball: ball model %s does not exist, change CarFootball.ball'):format(FIELD.ball))
    end

    if payload.ball and ballNetId == nil then
        ui.sound('kickoff')
        ui.effect('appear', field.toWorld(0.0, 0.0, BALL_DROP_HEIGHT))
    end

    inGame, running, overtime = true, payload.running == true, payload.overtime == true
    ballNetId = payload.ball
    scores = payload.scores
    vehicleIndex = payload.vehicle or vehicleIndex
    endsAt = ballNetId and payload.timeLeft and GetGameTimer() + payload.timeLeft or nil
    stoppedTime = not ballNetId and payload.timeLeft or nil
    lockSeatbelt()
    startLoop()
end)

lib.onClient(lib.CLIENT_EVENT.ROCKET_GOAL_SCORED, function(payload)
    local team = payload.team
    local sign = team == 'a' and 1 or -1
    local coords = payload.coords or field.toWorld(sign * (HALF_LENGTH + FIELD.goalDepth / 2), 0.0, FIELD.goalHeight / 2)
    local key = team == lib.cache.gameTeam and 'carfootball.goal_own' or 'carfootball.goal_other'

    ui.sound('goal')
    ui.sound('ballPop')
    ShakeGameplayCam('SMALL_EXPLOSION_SHAKE', 0.4)
    ui.effect('goal', coords)
    ui.effect('confetti', coords, TEAMS[team]?.rgb)
    ui.midsized(lib.locale('carfootball.goal_title'), lib.locale(key, getTeamLabel(team)), TEAMS[team]?.hudColour or hud.HUD_COLOURS.white, SHARD_DURATION)
end)

lib.onClient(lib.CLIENT_EVENT.ROCKET_OVERTIME_STARTED, function()
    ui.sound('periodOver')
    ui.midsized(lib.locale('carfootball.overtime_title'), lib.locale('carfootball.overtime'), hud.HUD_COLOURS.red, SHARD_DURATION)
end)

--- The arena is a scripted ymap out over the sea. A restart removes the old copy and requests it
--- again only once the session is up, a ymap swapped under the running game crashed the client.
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

    stopVehicleEffects()
    RemoveIpl(FIELD.ipl)
end)

startLoop = lib.activeLoop(function() return inGame end, function()
    if running then
        drawMatchHud()
        updateBallOwnership()
    else
        drawVehicleSelection()
    end
    updateVehicleControls()
end)
