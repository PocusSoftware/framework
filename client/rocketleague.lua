local Config = require('shared.config')
local field = require('shared.rocketleague')
local hud = require('shared.hud')
local ui = lib.ui

local FIELD <const> = Config.RocketLeague
local TEAMS <const> = FIELD.teams
local TEAM_TITLES <const> = { a = TEAMS.a.label:upper(), b = TEAMS.b.label:upper() }
local BOOST <const> = FIELD.boost
local COOLDOWN_RGB <const> = { 255, 60, 60 }
local SPIN_STOP <const> = 0.3 -- radians per second below which the script lets the spin go
local BALL_HASH <const> = math.floor(joaat(FIELD.ball))
local HALF_LENGTH <const> = field.HALF_LENGTH
local HALF_WIDTH <const> = FIELD.fieldWidth / 2
local HALF_GOAL <const> = field.HALF_GOAL
local GOAL_BACK <const> = HALF_LENGTH + FIELD.goalDepth
local IDLE_WAIT <const> = 500
local SHARD_DURATION <const> = 4000
local CONTROL_MARGIN <const> = 3.0 -- metres closer than everyone else before taking the ball over
local CAR_WALL_MARGIN <const> = 1.5 -- metres a car's middle stays inside the invisible walls
local LINE_HEIGHT <const> = 0.03 -- metres above the floor the markings are painted at, over the grass
local LINE_WIDTH <const> = 0.3 -- metres
-- Pitch markings, a real pitch's scaled up to this one, in metres.
local CENTRE_RADIUS <const> = 11.3
local BOX_HALF_WIDTH <const> = 25.0 -- penalty box
local BOX_DEPTH <const> = 20.5
local AREA_HALF_WIDTH <const> = 15.8 -- goal area
local AREA_DEPTH <const> = 6.8
local SPOT_DISTANCE <const> = 13.6 -- penalty spot from the goal line
local SPOT_RADIUS <const> = 0.35
local CORNER_RADIUS <const> = 1.25
local ARC_SAG <const> = 0.05 -- metres a curved line's straight pieces may stray from the curve
local SPOT_STEPS <const> = 8
local CULL_MARGIN <const> = math.rad(10) -- radians added around the view, so edges never pop
local CLOSEST_INTERVAL <const> = 250 -- ms between checks whether to take the ball over
local INPUT_VEH_ATTACK <const> = 69
local INPUT_VEH_ATTACK2 <const> = 70
local INPUT_VEH_EXIT <const> = 75
local INPUT_VEH_HORN <const> = 86
local INPUT_VEH_AIM <const> = 68 -- right mouse, the jump
local INPUT_VEH_MOVE_LR <const> = 59
local INPUT_VEH_ACCELERATE <const> = 71
local INPUT_VEH_BRAKE <const> = 72
local INPUT_VEH_HANDBRAKE <const> = 76
local INPUT_SPRINT <const> = 21 -- shift, the superslide
--- The game turns an airborne car from these itself, against the script's own air control.
local AIR_CONTROLS <const> = { 59, 60, 61, 62, 63, 64, 71, 72 }
local INPUT_VEH_ROCKET_BOOST <const> = 351
local INPUT_CELLPHONE_LEFT <const> = 174
local INPUT_CELLPHONE_RIGHT <const> = 175
local FLAG_FLY_THROUGH_WINDSCREEN <const> = 32
local MAX_EXHAUSTS <const> = 16
local FLAMES_OFFSET <const> = vec3(0.0, -2.3, 0.2) -- behind a car without exhaust bones
local WHEEL_BONES <const> = { 'wheel_lf', 'wheel_rf', 'wheel_lr', 'wheel_rr' }
local BEAM_OFFSETS <const> = { vec3(-0.8, 1.3, -0.4), vec3(0.8, 1.3, -0.4), vec3(-0.8, -1.3, -0.4), vec3(0.8, -1.3, -0.4) }
local BEAM_ROTATION <const> = vec3(180.0, 0.0, 0.0) -- the steam jet points up by default
local BEAM_TIME <const> = FIELD.beamTime * 1000
local MOD_TURBO <const> = 18
local MOD_XENON <const> = 22
local DODGE_DEADZONE <const> = 0.3
local STEER_DEADZONE <const> = 0.1
local UPRIGHT <const> = FIELD.upright
local SLIDE <const> = FIELD.superslide
local DOUBLE_JUMP_WINDOW <const> = FIELD.doubleJumpWindow * 1000
local VEHICLES <const> = FIELD.vehicles
local BALL_DROP_HEIGHT <const> = 2.0
local OVERTIME_RGB <const> = { 255, 60, 60 }
local FIELD_LINE_RGB <const> = { 255, 255, 255 }

---@type boolean whether this player is in a rocket league game
local inGame = false
local running = false
local overtime = false
---@type number? game timer when time runs out, nil while the clock is stopped
local endsAt
---@type number? ms left on the stopped clock
local stoppedTime
---@type integer?
local ballNetId
local scores = { a = 0, b = 0 }
local boost = BOOST.max
---@type number game timer until which an emptied boost waits before it refills
local boostCooldownUntil = 0
---@type integer? the ball entity this client last set up after taking it over
local controlledBall
---@type number metres from the ball's middle to its surface
local ballRadius = 0.0
---@type integer index into `RocketLeague.vehicles` the game plays with
local vehicleIndex = 1
---@type integer? the own car, once tuned
local tunedVehicle
---@type number game timer of the last jump off the ground
local jumpedAt = 0
local canDoubleJump = false
---@type boolean whether a double jump flip is still turning the car in the air
local flipping = false
---@type boolean whether a jump from a capsized car is rolling it back onto its wheels
local righting = false
local rightingElapsed = 0.0
---@type vector3? the car's spin in world space while this script steers it in the air. The
--- game's own spin is never read back, its axes are not the ones `SetEntityAngularVelocity`
--- takes, which broke flips and air roll.
local airSpin
---@type integer? the car whose boost sound plays
local boostSoundVehicle

local setFlames
local setBeams
---@type number game timer when the jump's steam beams end
local beamsUntil = 0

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

local function reset()
    inGame, running, overtime, endsAt, stoppedTime, ballNetId, scores, boost, controlledBall = false, false, false, nil, nil, nil, { a = 0, b = 0 }, BOOST.max, nil
    vehicleIndex, tunedVehicle, canDoubleJump, flipping, righting, airSpin, boostCooldownUntil = 1, nil, false, false, false, nil, 0
    setFlames(0, false)
    setBeams(0, false)
    setBoostSound(0, false)
    SetPedConfigFlag(lib.cache.ped, FLAG_FLY_THROUGH_WINDSCREEN, true)
end

-- Every kickoff respawns the car, it starts with a full boost.
lib.onCache('spawned', function(spawned)
    if spawned and inGame then
        boost, canDoubleJump, boostCooldownUntil = BOOST.max, false, 0
    end
end)

lib.onClient(lib.CLIENT_EVENT.ROCKET_STATE, function(payload)
    if payload.scores == nil then
        reset()
        return
    end

    if payload.ball and payload.ball ~= ballNetId and not IsModelInCdimage(BALL_HASH) then
        print(('rocketleague: ball model %s does not exist, change RocketLeague.ball'):format(FIELD.ball))
    end

    if payload.ball and ballNetId == nil then
        ui.sound('kickoff')
        ui.effect('appear', field.toWorld(0.0, 0.0, BALL_DROP_HEIGHT))
    end

    inGame, running, overtime = true, payload.running == true, payload.overtime == true
    ballNetId = payload.ball
    scores = payload.scores
    vehicleIndex = payload.vehicle or vehicleIndex

    -- The clock only runs while a ball is in play.
    endsAt = ballNetId and payload.timeLeft and GetGameTimer() + payload.timeLeft or nil
    stoppedTime = not ballNetId and payload.timeLeft or nil
end)

---@param team string
---@return string
local function teamLabel(team)
    return TEAMS[team]?.label or team
end

lib.onClient(lib.CLIENT_EVENT.ROCKET_GOAL, function(payload)
    local own = payload.team == lib.cache.gameTeam
    ui.sound('goal')

    -- The ball pops where it went in: the server removed it, the bomb ball explosion and
    -- confetti in the scoring team's colour take its place.
    local sign = payload.team == 'a' and 1 or -1
    local coords = payload.coords or field.toWorld(sign * (HALF_LENGTH + FIELD.goalDepth / 2), 0.0, FIELD.goalHeight / 2)
    ui.sound('ballPop')
    ShakeGameplayCam('SMALL_EXPLOSION_SHAKE', 0.4)
    local rgb = TEAMS[payload.team]?.rgb
    ui.effect('goal', coords)
    ui.effect('confetti', coords, rgb)
    local colour = TEAMS[payload.team]?.hudColour or hud.HUD_COLOURS.white
    ui.midsized(lib.locale('rocketleague.goal_title'), lib.locale(own and 'rocketleague.goal_own' or 'rocketleague.goal_other', teamLabel(payload.team)), colour, SHARD_DURATION)
end)

lib.onClient(lib.CLIENT_EVENT.ROCKET_OVERTIME, function()
    ui.sound('periodOver')
    ui.midsized(lib.locale('rocketleague.overtime_title'), lib.locale('rocketleague.overtime'), hud.HUD_COLOURS.red, SHARD_DURATION)
end)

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
local function isClosest(ball)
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

--- Keeps an entity inside the invisible side and end walls, which go on above the arena's
--- walls up to any height. The goal mouths stay open.
---@param entity integer
---@param margin number metres the entity's middle stays inside the walls
---@param bounce number share of the speed into a wall it bounces back with, 0 just stops
local function bounceOffWalls(entity, margin, bounce)
    local along, side, height = field.toField(GetEntityCoords(entity))
    local velocity = GetEntityVelocity(entity)
    local forward, right = field.FORWARD, field.RIGHT
    local va = velocity.x * forward.x + velocity.y * forward.y
    local vs = velocity.x * right.x + velocity.y * right.y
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

---@type number game timer of the next `isClosest` check, it walks every player
local nextClosestCheck = 0

--- The closest player simulates the ball, so their hits feel right. Taking it over also wakes
--- up its physics, a ball the server created starts without.
local function controlBall()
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
        if isClosest(ball) then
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

    -- The side fences have no collision, the ball stops at them with its surface.
    bounceOffWalls(ball, ballRadius, 1.0)
end

---@type integer[] looped flames out of every exhaust while boosting
local flames = {}
local flamesWanted = false
-- Bumped on every change, a start still loading the asset stops its flames if it is stale.
local flamesId = 0

--- Nitrous flames out of the exhausts while the car boosts, seen by every player.
---@param vehicle integer
---@param on boolean
function setFlames(vehicle, on)
    if on == flamesWanted then return end
    flamesWanted = on
    flamesId += 1
    local id = flamesId

    if not on then
        for i = 1, #flames do
            ui.stopEffect(flames[i])
        end
        flames = {}
        return
    end

    CreateThread(function()
        -- Attached to the car at each exhaust's spot, the effect does not show attached to the
        -- exhaust bones themselves.
        local started = {}
        local burst = VEHICLES[vehicleIndex].boostSteam
        if burst then
            started[1] = ui.attachEffect('steam', vehicle, burst.offset, burst.rotation)
        end
        for i = 1, burst and 0 or MAX_EXHAUSTS do
            local bone = GetEntityBoneIndexByName(vehicle, i == 1 and 'exhaust' or ('exhaust_%d'):format(i))
            if bone ~= -1 then
                local position = GetWorldPositionOfEntityBone(vehicle, bone)
                local offset = GetOffsetFromEntityGivenWorldCoords(vehicle, position.x, position.y, position.z)
                started[#started + 1] = ui.attachEffect('nitrous', vehicle, offset)
            end
        end
        if #started == 0 then
            started[1] = ui.attachEffect('nitrous', vehicle, FLAMES_OFFSET)
        end

        if id ~= flamesId then
            for i = 1, #started do
                ui.stopEffect(started[i])
            end
            return
        end
        flames = started
    end)
end

---@type integer[] looped steam jets under the car after a jump
local beams = {}
local beamsWanted = false
local beamsId = 0

--- Four steam beams shooting down out of the wheels, seen by every player.
---@param vehicle integer
---@param on boolean
function setBeams(vehicle, on)
    if on == beamsWanted then return end
    beamsWanted = on
    beamsId += 1
    local id = beamsId

    if not on then
        for i = 1, #beams do
            ui.stopEffect(beams[i])
        end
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
                offset = GetOffsetFromEntityGivenWorldCoords(vehicle, position.x, position.y, position.z) + vec3(0.0, 0.0, -0.2)
            end
            started[#started + 1] = ui.attachEffect('steam', vehicle, offset, BEAM_ROTATION)
        end

        if id ~= beamsId then
            for i = 1, #started do
                ui.stopEffect(started[i])
            end
            return
        end
        beams = started
    end)
end

--- Maxes out the mods in `RocketLeague.tuning`, plus turbo and xenon lights, applies the
--- car's handling overrides and keeps it from taking any damage, dents included.
---@param vehicle integer
local function tune(vehicle)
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
local function setSpin(vehicle, spin)
    SetEntityAngularVelocity(vehicle, spin.x, spin.y, spin.z)
end

--- Whether the car lies on its roof or side close to the ground.
---@param vehicle integer
---@return boolean
local function isCapsized(vehicle)
    local _, _, up = GetEntityMatrix(vehicle)
    return up.z < UPRIGHT.threshold and GetEntityHeightAboveGround(vehicle) < UPRIGHT.groundHeight
end

-- Rocket League's air control: torque in the car's own axes, strong damping, 5.5 rad/s cap.
-- Values are the community-measured ones (rad/s^2 per full input / damping per second).
local MAX_SPIN <const> = FIELD.maxSpin or 5.5
local AIR_ACCEL <const> = { pitch = 12.0, roll = 36.0, yaw = 9.0 }
local AIR_DAMP <const> = { pitch = 2.8, roll = 4.0, yaw = 1.9 }
-- A dodge torques the car for 0.65 s, long enough to bring it round to its wheels again.
local FLIP_TIME <const> = FIELD.flipTime or 0.65
local FLIP_ANGLE <const> = FIELD.flipAngle or (math.pi * 2)
local FLIP_RATE <const> = FLIP_ANGLE / FLIP_TIME
local FLIP_GRACE <const> = 0.2 -- s after the dodge before touching something ends it
local AIR_DELAY <const> = 50 -- ms with no wheel down before the air control takes over
local WHEEL_CONTACT <const> = 0.001

---@type boolean any wheel on the ground
local grounded = true
---@type boolean no wheel on the ground for `AIR_DELAY`
local airborne = false
---@type number? game timer since no wheel touched
local offGroundSince
---@type vector3? world axis of the running flip
local flipAxis
---@type vector3? the car's right vector at the dodge, the axis a cancel takes out
local flipRight
---@type number pitch direction of the dodge, -1 front flip, 1 back flip, 0 none
local flipPitch = 0.0
local flipElapsed = 0.0
---@type vector3? the car's up at the start of the flip (or of the part left after a cancel)
local flipUp
---@type number angle the flip still has to turn from `flipUp`, and what it measured so far
local flipTarget, flipDone, flipLastAngle = 0.0, 0.0, 0.0
local FLIP_MAX_TIME <const> = FLIP_TIME * 2.5


--- RL only gives air control with every wheel off the ground. A car with one or two wheels
--- still down is on the ground: no air control, and it can still jump.
---@param vehicle integer
local function updateGround(vehicle)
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

--- Jump off the ground, then a second jump in the air. With a direction held the second one
--- is a dodge that way and spins the car with it: W a front flip, S a back flip, A and D a
--- barrel roll to that side. See `spinFlip`. A jump while capsized rolls the car back onto
--- its wheels instead.
---@param vehicle integer
---@param velocity vector3
---@return vector3
local function jump(vehicle, velocity)
    local now = GetGameTimer()

    -- Only a capsized car lying there rolls back, one tumbling upside down in the air can still
    -- double jump and dodge.
    if isCapsized(vehicle) and math.abs(velocity.z) < 1.5 then
        -- The roll itself runs in `spinFlip`, it stops once the car is upright.
        flipping, airSpin, righting, rightingElapsed = false, nil, true, 0.0
        ui.sound('hop')
        return vec3(velocity.x, velocity.y, math.max(velocity.z, 0.0) + UPRIGHT.lift)
    end

    if grounded and now - jumpedAt > 120 then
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

    -- Spinning around -right tips the nose down, around forward drops the right side.
    flipAxis = norm(right * -ahead + forward * side)
    flipElapsed, flipDone, flipLastAngle, flipTarget = 0.0, 0.0, 0.0, FLIP_ANGLE
    flipUp = up
    flipRight = right
    flipPitch = math.abs(ahead) >= DODGE_DEADZONE and -ahead / math.abs(ahead) or 0.0
    flipping, airSpin = true, nil
    setSpin(vehicle, flipAxis * FLIP_RATE)

    return velocity + flat * FIELD.dodgeVelocity + vec3(0.0, 0.0, FIELD.jumpVelocity / 2)
end

--- Turns the car around the dodge's axis until it has really turned `FLIP_ANGLE`. The turn is
--- measured on the car itself, not assumed from the spin it was given, so the game's own
--- damping can't leave it short and stuck sideways. Touching the ground ends it, a hit by
--- the ball does not. The same function rolls a capsized car back upright after its jump.
---@param vehicle integer
---@param frameTime number
local function spinFlip(vehicle, frameTime)
    if righting then
        local forward, right, up = GetEntityMatrix(vehicle)
        rightingElapsed += frameTime
        if up.z >= 0.95 or rightingElapsed > 1.5 then
            righting = false
            airSpin = vec3(0.0, 0.0, 0.0)
            setSpin(vehicle, airSpin)
            return
        end
        -- Rolling around forward moves the up vector toward right, so roll toward world up.
        -- Slows down as it gets close to upright.
        local rate = UPRIGHT.spin * math.min(1.0, math.max((0.95 - up.z) * 3.0, 0.3))
        setSpin(vehicle, forward * ((right.z >= 0 and 1 or -1) * rate))
        return
    end

    if not flipping then return end

    flipElapsed += frameTime
    if flipElapsed > FLIP_MAX_TIME or (flipElapsed > FLIP_GRACE and grounded) then
        flipping, flipAxis, airSpin = false, nil, nil
        return
    end

    -- Pitching against the dodge cancels its pitch part: a front or back flip stops, a
    -- diagonal one keeps its roll.
    if flipPitch ~= 0.0 then
        local pitchIn = GetDisabledControlNormal(0, INPUT_VEH_BRAKE) - GetDisabledControlNormal(0, INPUT_VEH_ACCELERATE)
        if pitchIn * flipPitch < -0.5 then
            local rest = flipAxis - flipRight * (flipAxis?.x * flipRight?.x + flipAxis?.y * flipRight?.y + flipAxis?.z * flipRight?.z)
            flipPitch = 0.0
            if #rest < 0.2 then
                flipTarget = flipDone
            else
                -- What is left turns around the new axis, measured from here.
                flipAxis = rest / #rest
                flipTarget -= flipDone
                flipDone, flipLastAngle = 0.0, 0.0
                local _, _, up = GetEntityMatrix(vehicle)
                flipUp = up
            end
        end
    end

    -- How far the car's up vector has turned around the axis, unwrapped frame by frame.
    local _, _, up = GetEntityMatrix(vehicle)
    local cross = vec3(flipUp?.y * up.z - flipUp?.z * up.y, flipUp?.z * up.x - flipUp?.x * up.z, flipUp?.x * up.y - flipUp?.y * up.x)
    local angle = math.atan(
        cross.x * flipAxis?.x + cross.y * flipAxis?.y + cross.z * flipAxis?.z,
        flipUp?.x * up.x + flipUp?.y * up.y + flipUp?.z * up.z
    )
    local delta = angle - flipLastAngle
    if delta > math.pi then delta -= math.pi * 2 elseif delta < -math.pi then delta += math.pi * 2 end
    flipDone += delta
    flipLastAngle = angle

    local left = flipTarget - flipDone
    if left <= 0.05 then
        -- Done: stop the spin, the air control takes over from still.
        flipping, flipAxis, airSpin = false, nil, vec3(0.0, 0.0, 0.0)
        setSpin(vehicle, airSpin)
        return
    end

    -- Full speed, easing off over the last part so it stops on its wheels.
    local rate = math.min(FLIP_RATE, math.max(left * 8.0, 1.0))
    setSpin(vehicle, flipAxis * rate)
end

--- Air control, only with every wheel off the ground. W tips the nose down, S lifts it. A and
--- D turn the car (yaw), with shift held they roll it instead (air roll). Every axis gets
--- torque from the input and damping against its own spin, a held pitch or yaw axis is not
--- damped, roll always is. The spin is capped at `MAX_SPIN`.
---@param vehicle integer
---@param frameTime number
local function airControl(vehicle, frameTime)
    if flipping or righting then return end
    -- Upside down in the air still steers, a car resting on its roof is in contact below.
    if not airborne then
        airSpin = nil
        return
    end

    -- A hit hands the spin to the game's physics, the next frame starts from it.
    if HasEntityCollidedWithAnything(vehicle) then
        airSpin = nil
        return
    end

    local side = GetDisabledControlNormal(0, INPUT_VEH_MOVE_LR)
    local ahead = GetDisabledControlNormal(0, INPUT_VEH_ACCELERATE) - GetDisabledControlNormal(0, INPUT_VEH_BRAKE)
    if math.abs(side) < STEER_DEADZONE then side = 0.0 end
    if math.abs(ahead) < STEER_DEADZONE then ahead = 0.0 end

    local rolling = IsDisabledControlPressed(0, INPUT_SPRINT)
    local pitchIn = -ahead -- about right, positive lifts the nose
    local rollIn = rolling and side or 0.0 -- about forward, positive drops the right side
    local yawIn = rolling and 0.0 or -side -- about up, positive turns left

    if airSpin == nil and pitchIn == 0.0 and rollIn == 0.0 and yawIn == 0.0 then return end

    local forward, right, up = GetEntityMatrix(vehicle)
    local spin = airSpin or vec3(0.0, 0.0, 0.0)
    local pitch = spin.x * right.x + spin.y * right.y + spin.z * right.z
    local roll = spin.x * forward.x + spin.y * forward.y + spin.z * forward.z
    local yaw = spin.x * up.x + spin.y * up.y + spin.z * up.z

    pitch += (AIR_ACCEL.pitch * pitchIn - AIR_DAMP.pitch * pitch * (1.0 - math.abs(pitchIn))) * frameTime
    roll += (AIR_ACCEL.roll * rollIn - AIR_DAMP.roll * roll) * frameTime
    yaw += (AIR_ACCEL.yaw * yawIn - AIR_DAMP.yaw * yaw * (1.0 - math.abs(yawIn))) * frameTime

    spin = right * pitch + forward * roll + up * yaw
    local speed = #spin
    if speed > MAX_SPIN then
        spin *= MAX_SPIN / speed
    end

    if speed < SPIN_STOP and pitchIn == 0.0 and rollIn == 0.0 and yawIn == 0.0 then
        airSpin = nil
        setSpin(vehicle, vec3(0.0, 0.0, 0.0))
        return
    end

    airSpin = spin
    setSpin(vehicle, spin)
end

--- Grip on the ground. Normally the car cancels its sideways sliding so turns don't drift.
--- While shift is held it superslides instead: much less grip so the car slides out, and it
--- turns in sharper with the steering.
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
    local sideways = velocity.x * right.x + velocity.y * right.y
    velocity -= vec3(right.x, right.y, 0.0) * (sideways * math.min((sliding and SLIDE.grip or FIELD.grip) * frameTime, 1.0))
    SetEntityVelocity(vehicle, velocity.x, velocity.y, velocity.z)

    if not sliding then
        return velocity
    end

    -- Steering right lowers the heading, so it spins the other way around up.
    local steer = GetDisabledControlNormal(0, INPUT_VEH_MOVE_LR)
    local speed = #velocity.xy
    if math.abs(steer) > STEER_DEADZONE and speed >= SLIDE.minSpeed then
        local turn = SLIDE.turnRate * math.min(speed / SLIDE.fullSpeed, 1.0)
        -- On its wheels the car only turns, around world up.
        setSpin(vehicle, vec3(0.0, 0.0, -steer * turn))
    end
    return velocity
end

--- Boost on attack, jump on right click, drift on shift, no getting out and a car that
--- does not break. Boost, jumps and the grip wait for the countdown, disabled controls still
--- read while the player is frozen.
local function controlCar()
    DisableControlAction(0, INPUT_VEH_EXIT, true)
    DisableControlAction(0, INPUT_VEH_ATTACK, true)
    DisableControlAction(0, INPUT_VEH_ATTACK2, true)
    DisableControlAction(0, INPUT_VEH_HORN, true)
    DisableControlAction(0, INPUT_VEH_AIM, true)
    DisableControlAction(0, INPUT_VEH_ROCKET_BOOST, true)
    DisableControlAction(0, INPUT_SPRINT, true)

    local ped = lib.cache.ped
    SetPedConfigFlag(ped, FLAG_FLY_THROUGH_WINDSCREEN, false)

    local vehicle = GetVehiclePedIsIn(ped, false)
    if vehicle == 0 or IsEntityDead(ped) then
        setFlames(0, false)
        setBeams(0, false)
        setBoostSound(0, false)
        flipping, righting, airSpin = false, false, nil
        return
    end
    SetEntityInvincible(vehicle, true)

    if tunedVehicle ~= vehicle and NetworkHasControlOfEntity(vehicle) then
        tunedVehicle = vehicle
        tune(vehicle)
    end

    -- The freeze from the spawn only holds once the car is ours, these always do.
    if not lib.cache.spawned then
        DisableControlAction(0, INPUT_VEH_ACCELERATE, true)
        DisableControlAction(0, INPUT_VEH_BRAKE, true)
        DisableControlAction(0, INPUT_VEH_HANDBRAKE, true)
        setFlames(vehicle, false)
        setBeams(0, false)
        setBoostSound(0, false)
        if GetHasRocketBoost(vehicle) and IsVehicleRocketBoostActive(vehicle) then
            SetVehicleRocketBoostActive(vehicle, false)
        end
        return
    end

    -- In the air only the script turns the car, the game's own air control would spin it back.
    -- The disabled keys still read for the dodge and air roll.
    updateGround(vehicle)
    if not grounded then
        for i = 1, #AIR_CONTROLS do
            DisableControlAction(0, AIR_CONTROLS[i], true)
        end
    end

    local frameTime = GetFrameTime()
    spinFlip(vehicle, frameTime)
    airControl(vehicle, frameTime)
    local velocity = applyGrip(vehicle, GetEntityVelocity(vehicle), frameTime)

    if IsDisabledControlJustPressed(0, INPUT_VEH_AIM) then
        local jumped = jump(vehicle, velocity)
        if jumped ~= velocity then
            velocity = jumped
            SetEntityVelocity(vehicle, velocity.x, velocity.y, velocity.z)
        end
    end

    local cooling = GetGameTimer() < boostCooldownUntil
    local boosting = not cooling and IsDisabledControlPressed(0, INPUT_VEH_ATTACK) and boost > 0
    -- A car with its own rocket (the Rocket Voltic) fires it, with its flames, sound and push.
    -- The meter here still decides when, the rocket's own charge is kept full.
    local rocket = GetHasRocketBoost(vehicle)
    if rocket then
        SetVehicleRocketBoostPercentage(vehicle, 100.0)
        if boosting ~= IsVehicleRocketBoostActive(vehicle) then
            SetVehicleRocketBoostActive(vehicle, boosting)
        end
    end
    setFlames(vehicle, boosting and not rocket)
    setBeams(vehicle, VEHICLES[vehicleIndex].jumpBeams == true and GetGameTimer() < beamsUntil)
    setBoostSound(vehicle, boosting and not rocket)

    if boosting then
        boost = math.max(boost - BOOST.drain * frameTime, 0)
        if boost == 0 then
            boostCooldownUntil = GetGameTimer() + BOOST.cooldown * 1000
            ui.sound('back')
        end
        local forward = GetEntityForwardVector(vehicle)
        if not rocket and velocity.x * forward.x + velocity.y * forward.y + velocity.z * forward.z < BOOST.maxSpeed then
            -- Added to the velocity, so gravity still pulls a boosting car down.
            velocity += forward * (BOOST.acceleration * frameTime)
            SetEntityVelocity(vehicle, velocity.x, velocity.y, velocity.z)
        end
    elseif not cooling then
        boost = math.min(boost + BOOST.regen * frameTime, BOOST.max)
    end

    -- A car jumping or boosting over the arena's walls stops at the invisible ones.
    bounceOffWalls(vehicle, CAR_WALL_MARGIN, 0.0)
end

--- Plain numbers instead of vectors, so drawing them allocates nothing each frame.
---@class Marking
---@field [integer] number the three corners as x, y, z one after another
---@field x number centre
---@field y number
---@field z number
---@field radius number metres from the centre to its farthest point

--- Triangles of the painted pitch markings in world space, built once.
---@type Marking[]
local markings = {}

---@param a vector3
---@param b vector3
---@param c vector3
local function addTriangle(a, b, c)
    local centre = (a + b + c) / 3
    local radius = math.max(#(a - centre), #(b - centre), #(c - centre))
    markings[#markings + 1] = {
        a.x, a.y, a.z, b.x, b.y, b.z, c.x, c.y, c.z,
        x = centre.x, y = centre.y, z = centre.z, radius = radius,
    }
end

--- A painted straight line between two field points (along, side), stretched by half its width
--- at both ends so corners close. DRAW_POLY only shows one side, along and side make a left-handed
--- pair on the ground, so the points go clockwise in field terms to face up in the world.
---@param from vector2
---@param to vector2
local function paintLine(from, to)
    local direction = (to - from) / #(to - from)
    from, to = from - direction * (LINE_WIDTH / 2), to + direction * (LINE_WIDTH / 2)
    local left = vec2(-direction.y, direction.x) * (LINE_WIDTH / 2)
    local toWorld = field.toWorld
    local a, b = toWorld(from.x - left.x, from.y - left.y, LINE_HEIGHT), toWorld(to.x - left.x, to.y - left.y, LINE_HEIGHT)
    local c, d = toWorld(to.x + left.x, to.y + left.y, LINE_HEIGHT), toWorld(from.x + left.x, from.y + left.y, LINE_HEIGHT)
    addTriangle(a, c, b)
    addTriangle(a, d, c)
end

--- A painted arc around a field point, angles in radians from the field's length. Small arcs
--- get fewer pieces, each piece strays at most `ARC_SAG` from the true curve.
---@param centre vector2
---@param radius number
---@param from number
---@param to number
local function paintArc(centre, radius, from, to)
    local step = 2 * math.acos(math.max(1 - ARC_SAG / radius, -1))
    local steps = math.max(math.ceil(math.abs(to - from) / step), 1)
    local last = centre + vec2(math.cos(from), math.sin(from)) * radius
    for i = 1, steps do
        local angle = from + (to - from) * i / steps
        local point = centre + vec2(math.cos(angle), math.sin(angle)) * radius
        paintLine(last, point)
        last = point
    end
end

---@param centre vector2
local function paintSpot(centre)
    local toWorld = field.toWorld
    local middle = toWorld(centre.x, centre.y, LINE_HEIGHT)
    for i = 1, SPOT_STEPS do
        local a, b = math.pi * 2 * (i - 1) / SPOT_STEPS, math.pi * 2 * i / SPOT_STEPS
        local p = centre + vec2(math.cos(a), math.sin(a)) * SPOT_RADIUS
        local q = centre + vec2(math.cos(b), math.sin(b)) * SPOT_RADIUS
        addTriangle(middle, toWorld(q.x, q.y, LINE_HEIGHT), toWorld(p.x, p.y, LINE_HEIGHT))
    end
end

--- Touch and goal lines, halfway line, centre circle and spot, both boxes, penalty spots and
--- arcs, and the corner arcs. The lines sit on the field's edge, inside the walls.
local function buildMarkings()
    local length, width = HALF_LENGTH - LINE_WIDTH / 2, HALF_WIDTH - LINE_WIDTH / 2
    local corners = { vec2(-length, -width), vec2(length, -width), vec2(length, width), vec2(-length, width) }
    for i = 1, #corners do
        paintLine(corners[i], corners[i % #corners + 1])
    end
    paintLine(vec2(0.0, -width), vec2(0.0, width))
    paintArc(vec2(0.0, 0.0), CENTRE_RADIUS, 0.0, math.pi * 2)
    paintSpot(vec2(0.0, 0.0))

    for _, sign in ipairs({ -1, 1 }) do
        local goalLine = sign * length
        for _, size in ipairs({ { BOX_HALF_WIDTH, BOX_DEPTH }, { AREA_HALF_WIDTH, AREA_DEPTH } }) do
            local front = goalLine - sign * size[2]
            paintLine(vec2(goalLine, -size[1]), vec2(front, -size[1]))
            paintLine(vec2(front, -size[1]), vec2(front, size[1]))
            paintLine(vec2(front, size[1]), vec2(goalLine, size[1]))
        end

        local spot = vec2(goalLine - sign * SPOT_DISTANCE, 0.0)
        paintSpot(spot)
        -- The part of the penalty arc outside the box, facing the centre.
        local reach = math.acos((BOX_DEPTH - SPOT_DISTANCE) / CENTRE_RADIUS)
        local facing = sign > 0 and math.pi or 0.0
        paintArc(spot, CENTRE_RADIUS, facing - reach, facing + reach)

        for _, side in ipairs({ -1, 1 }) do
            local start = sign > 0 and math.pi or 0.0
            local turn = sign * side > 0 and math.pi / 2 or -math.pi / 2
            paintArc(vec2(goalLine, side * width), CORNER_RADIUS, start, start + turn)
        end
    end
end

buildMarkings()

local DrawPoly = DrawPoly

--- The painted pitch markings on the turf. Only the triangles inside the camera's view cone are
--- drawn, every DrawPoly is a native call each frame.
local function drawField()
    local camera = GetFinalRenderedCamCoord()
    local rotation = GetFinalRenderedCamRot(2)
    local pitch, yaw = math.rad(rotation.x), math.rad(rotation.z)
    local fx, fy, fz = -math.sin(yaw) * math.cos(pitch), math.cos(yaw) * math.cos(pitch), math.sin(pitch)
    -- The cone around the view reaches the screen's corners.
    local halfHeight = math.tan(math.rad(GetFinalRenderedCamFov()) / 2)
    local width, height = GetActualScreenResolution()
    local halfDiagonal = halfHeight * math.sqrt(1 + (width / height) ^ 2)
    local cone = math.min(math.atan(halfDiagonal) + CULL_MARGIN, math.pi / 2)
    local coneSin, coneCos = math.sin(cone), math.cos(cone)

    local r, g, b = FIELD_LINE_RGB[1], FIELD_LINE_RGB[2], FIELD_LINE_RGB[3]
    local camX, camY, camZ = camera.x, camera.y, camera.z
    local sqrt, max = math.sqrt, math.max
    for i = 1, #markings do
        local tri = markings[i]
        local ox, oy, oz = tri.x - camX, tri.y - camY, tri.z - camZ
        local along = ox * fx + oy * fy + oz * fz
        local across = sqrt(max(ox * ox + oy * oy + oz * oz - along * along, 0.0))
        -- Distance outside the cone's surface, the triangle shows unless it is all past it.
        if across * coneCos - along * coneSin <= tri.radius then
            DrawPoly(tri[1], tri[2], tri[3], tri[4], tri[5], tri[6], tri[7], tri[8], tri[9], r, g, b, 255)
        end
    end
end

---@type InstructionalButton[]?
local driveButtons
---@type InstructionalButton[]?
local pickButtons
---@type table<integer, string> boost percent -> its timer bar text
local boostTexts = {}

--- GTA Online style timer bars: time or overtime at the bottom, boost, then both scores.
local function drawHud()
    if overtime then
        ui.timerBar(1, lib.locale('rocketleague.hud_overtime'), '', OVERTIME_RGB)
    else
        local left = endsAt and endsAt - GetGameTimer() or stoppedTime
        ui.timerBar(1, lib.locale('rocketleague.hud_time'), left and hud.formatTime(left) or '--:--')
        if endsAt then
            ui.timerWarning('rocketleague', endsAt - GetGameTimer())
        end
    end

    local cooldownLeft = boostCooldownUntil - GetGameTimer()
    if cooldownLeft > 0 then
        ui.timerBar(2, lib.locale('rocketleague.hud_boost_cooldown'), hud.formatTime(cooldownLeft), COOLDOWN_RGB)
    else
        local percent = math.floor(boost / BOOST.max * 100)
        local boostText = boostTexts[percent]
        if boostText == nil then
            boostText = ('%d%%'):format(percent)
            boostTexts[percent] = boostText
        end
        ui.timerBar(2, lib.locale('rocketleague.hud_boost'), boostText)
    end
    ui.timerBar(3, TEAM_TITLES.b, tostring(scores.b or 0), TEAMS.b.rgb)
    ui.timerBar(4, TEAM_TITLES.a, tostring(scores.a or 0), TEAMS.a.rgb)

    driveButtons = driveButtons or {
        { control = INPUT_VEH_ATTACK, label = lib.locale('rocketleague.button_boost') },
        { control = INPUT_VEH_AIM, label = lib.locale('rocketleague.button_jump') },
        { control = INPUT_SPRINT, label = lib.locale('rocketleague.button_slide') },
    }
    ui.instructional(driveButtons)
end

--- In the lobby, left and right pick the car everyone plays with.
local function drawVehiclePick()
    if lib.cache.game?.state ~= 'lobby' then return end

    local step = IsControlJustPressed(0, INPUT_CELLPHONE_RIGHT) and 1 or IsControlJustPressed(0, INPUT_CELLPHONE_LEFT) and -1 or 0
    if step ~= 0 then
        ui.sound('navLeftRight')
        lib.emitServer(lib.SERVER_EVENT.ROCKET_VEHICLE_PICKED, { index = (vehicleIndex - 1 + step) % #VEHICLES + 1 })
    end

    ui.timerBar(2, lib.locale('rocketleague.hud_vehicle'), VEHICLES[vehicleIndex].label)
    pickButtons = pickButtons or {
        { control = INPUT_CELLPHONE_LEFT, label = '' },
        { control = INPUT_CELLPHONE_RIGHT, label = lib.locale('rocketleague.button_vehicle') },
    }
    ui.instructional(pickButtons)
end

-- The arena is a scripted ymap, loaded at start so it is there before any car spawns. Out over
-- the sea, it only streams in for players near it. A restart removes it first and requests it
-- again only once the session is up and the old copy is gone, a ymap swapped under the running
-- game crashed the client.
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

    setFlames(0, false)
    setBeams(0, false)
    setBoostSound(0, false)
    RemoveIpl(FIELD.ipl)
end)

-- Draws the field, runs the ball for the closest player and the car controls.
CreateThread(function()
    while true do
        if not inGame then
            Wait(IDLE_WAIT)
        else
            drawField()
            if running then
                drawHud()
                controlBall()
            else
                drawVehiclePick()
            end
            controlCar()
            Wait(0)
        end
    end
end)
