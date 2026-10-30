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
local LINE_HEIGHT <const> = 0.02 -- metres above the turf the markings are painted at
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
local ARC_STEP <const> = math.rad(7.5) -- radians a curved line turns per painted piece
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
--- Steering, A and D roll a tilted car on some of its wheels instead.
local STEER_CONTROLS <const> = { 59, 63, 64 }
local INPUT_VEH_ROCKET_BOOST <const> = 351
local INPUT_CELLPHONE_LEFT <const> = 174
local INPUT_CELLPHONE_RIGHT <const> = 175
local FLAG_FLY_THROUGH_WINDSCREEN <const> = 32
local MAX_EXHAUSTS <const> = 16
local FLAMES_OFFSET <const> = vec3(0.0, -2.3, 0.2) -- behind a car without exhaust bones
local MOD_TURBO <const> = 18
local MOD_XENON <const> = 22
local DODGE_DEADZONE <const> = 0.3
local STEER_DEADZONE <const> = 0.1
local AIR_ROLL <const> = FIELD.airRoll
local UPRIGHT <const> = FIELD.upright
local SLIDE <const> = FIELD.superslide
local DOUBLE_JUMP_WINDOW <const> = FIELD.doubleJumpWindow * 1000
local JUMP_GRACE <const> = FIELD.jumpGrace * 1000
local CORRECT_TIME <const> = UPRIGHT.correctTime * 1000
local WHEEL_CONTACT <const> = 0.01 -- suspension compression above which a wheel touches the ground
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
---@type integer index into `RocketLeague.vehicles` the game plays with
local vehicleIndex = 1
---@type integer? the own car, once tuned
local tunedVehicle
---@type number game timer of the last jump off the ground
local jumpedAt = 0
local canDoubleJump = false
---@type boolean whether a double jump flip is still slowing down in the air
local flipping = false
---@type number, number the stick direction of the running flip, W and D positive, unit length
local flipAhead, flipSide = 0.0, 0.0
---@type boolean whether the stick was held against the running flip
local flipCancelled = false
---@type boolean whether the stick held from a cancelled flip waits for a release before it rolls
local rollLocked = false
---@type number game timer until which a hop on some wheels turns the car level, 0 when not
local rightingUntil = 0
---@type vector3? the car's spin in world space while this script steers it in the air. The
--- game's own spin is never read back, its axes are not the ones `SetEntityAngularVelocity`
--- takes, which broke flips and air roll.
local airSpin
---@type integer? the car whose boost sound plays
local boostSoundVehicle

local setFlames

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
    vehicleIndex, tunedVehicle, canDoubleJump, flipping, airSpin, boostCooldownUntil = 1, nil, false, false, nil, 0
    flipCancelled, rollLocked, rightingUntil = false, false, 0
    setFlames(0, false)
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
    end

    bounceOffWalls(ball, 0.0, 1.0)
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
        for i = 1, MAX_EXHAUSTS do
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

---@param vehicle integer
---@return boolean
local function isTilted(vehicle)
    local _, _, up = GetEntityMatrix(vehicle)
    return up.z < AIR_ROLL.groundTilt
end

---@alias WheelContact 'all' | 'some' | 'none'

--- How many wheels touch the ground. Right after a jump the wheels are still compressed, the
--- car counts as in the air already.
---@param vehicle integer
---@return WheelContact
local function wheelContact(vehicle)
    if GetGameTimer() - jumpedAt < JUMP_GRACE then return 'none' end
    if IsVehicleOnAllWheels(vehicle) then return 'all' end

    for i = 0, GetVehicleNumberOfWheels(vehicle) - 1 do
        if GetVehicleWheelSuspensionCompression(vehicle, i) > WHEEL_CONTACT then
            return 'some'
        end
    end
    return 'none'
end

---@return number side A and D, D positive
---@return number ahead W and S, W positive
local function stick()
    local side = GetDisabledControlNormal(0, INPUT_VEH_MOVE_LR)
    local ahead = GetDisabledControlNormal(0, INPUT_VEH_ACCELERATE) - GetDisabledControlNormal(0, INPUT_VEH_BRAKE)
    return side, ahead
end

--- Hands a flip's spin back to the game. A stick still held against it has to be let go before
--- it air rolls, it would turn straight into the other way.
local function endFlip()
    flipping, airSpin, rollLocked, flipCancelled = false, nil, flipCancelled, false
end

--- Jump off the ground, then a second jump in the air. With a direction held the second one
--- is a dodge that way and spins the car with it: W a front flip, S a back flip, A and D a
--- barrel roll to that side. The spin starts at `flipSpeed` and slows down by itself, see
--- `spinFlip`. A jump while capsized rolls the car back onto its wheels instead, one on only
--- some wheels hops and turns the car level, see `rightCar`.
---@param vehicle integer
---@param velocity vector3
---@param contact WheelContact
---@return vector3
local function jump(vehicle, velocity, contact)
    local now = GetGameTimer()

    if isCapsized(vehicle) then
        local forward, right = GetEntityMatrix(vehicle)
        -- Rolling around forward moves the up vector toward right, so roll toward world up.
        local spin = forward * ((right.z >= 0 and 1 or -1) * UPRIGHT.spin)
        flipping, airSpin, rightingUntil = false, nil, 0
        setSpin(vehicle, spin)
        ui.sound('hop')
        return vec3(velocity.x, velocity.y, math.max(velocity.z, 0.0) + UPRIGHT.lift)
    end

    if contact == 'all' then
        jumpedAt, canDoubleJump = now, true
        ui.sound('hop')
        return vec3(velocity.x, velocity.y, velocity.z + FIELD.jumpVelocity)
    end

    if contact == 'some' then
        jumpedAt, canDoubleJump, rightingUntil = now, false, now + CORRECT_TIME
        flipping, airSpin = false, nil
        ui.sound('hop')
        return vec3(velocity.x, velocity.y, math.max(velocity.z, 0.0) + UPRIGHT.correctLift)
    end

    if not canDoubleJump or now - jumpedAt > DOUBLE_JUMP_WINDOW then
        return velocity
    end
    canDoubleJump = false
    ui.sound('hop')

    local side, ahead = stick()
    if math.abs(side) < DODGE_DEADZONE and math.abs(ahead) < DODGE_DEADZONE then
        return vec3(velocity.x, velocity.y, math.max(velocity.z, 0.0) + FIELD.jumpVelocity)
    end

    local forward, right = GetEntityMatrix(vehicle)
    local flat = norm(vec3(forward.x * ahead + right.x * side, forward.y * ahead + right.y * side, 0.0))

    -- Spinning around -right tips the nose down, around forward drops the right side.
    local spin = norm(right * -ahead + forward * side) * FIELD.flipSpeed
    setSpin(vehicle, spin)
    flipping, airSpin, flipCancelled, rightingUntil = true, spin, false, 0
    local length = math.sqrt(ahead * ahead + side * side)
    flipAhead, flipSide = ahead / length, side / length

    return velocity + flat * FIELD.dodgeVelocity + vec3(0.0, 0.0, FIELD.jumpVelocity / 2)
end

--- Slows a flip's spin down in the air. The stick held against the flip's direction slows it
--- down harder, the more the further it is pulled, until it stops: the flip cancel. It never
--- spins the car back. The flip ends once the car is back on its wheels, landing does not stop
--- the spin, the wheels and physics take over.
---@param vehicle integer
---@param contact WheelContact
---@param frameTime number
local function spinFlip(vehicle, contact, frameTime)
    if not flipping or airSpin == nil then return end

    -- Hitting the ground, a wall or the ball hands the spin back to the game's physics.
    if contact == 'all' or HasEntityCollidedWithAnything(vehicle) then
        endFlip()
        return
    end

    local damping = FIELD.flipDamping
    local side, ahead = stick()
    local against = -(side * flipSide + ahead * flipAhead)
    if against > DODGE_DEADZONE then
        damping += FIELD.flipCancel * math.min(against, 1.0)
        flipCancelled = true
    end

    airSpin = airSpin * math.max(1.0 - damping * frameTime, 0.0)
    if #airSpin < SPIN_STOP then
        endFlip()
        return
    end
    setSpin(vehicle, airSpin)
end

--- Turns the car level after a hop on some wheels, until it is level, back on all wheels or
--- `upright.correctTime` ran out.
---@param vehicle integer
---@param contact WheelContact
local function rightCar(vehicle, contact)
    if rightingUntil == 0 then return end

    local _, _, up = GetEntityMatrix(vehicle)
    if contact == 'all' or up.z > UPRIGHT.level or GetGameTimer() > rightingUntil then
        rightingUntil = 0
        return
    end

    -- Spinning around up x world up tips the up vector toward world up, its length is the sine
    -- of the tilt, so the turn slows down as the car comes level.
    setSpin(vehicle, vec3(up.y, -up.x, 0.0) * UPRIGHT.correctSpin)
end

--- W, S, A and D spin the car in the air: W tips the nose down, S lifts it, A rolls left, D
--- rolls right. The spin builds up slowly and is capped at `airRoll.maxSpeed` around the held
--- direction, a faster spin from a dodge is never cut down. During a flip the stick along its
--- direction is the flip cancel, see `spinFlip`, only the rest steers. A tilted car on some of
--- its wheels rolls with A and D, weaker, W and S still drive it.
---@param vehicle integer
---@param contact WheelContact
---@param frameTime number
local function airRoll(vehicle, contact, frameTime)
    if contact == 'all' or rightingUntil ~= 0 or isCapsized(vehicle) then
        if not flipping then airSpin = nil end
        if contact == 'all' then rollLocked = false end
        return
    end

    local side, ahead = stick()
    local scale = 1.0
    if contact == 'some' then
        side, ahead, scale = isTilted(vehicle) and side or 0.0, 0.0, AIR_ROLL.groundFactor
    end
    if flipping then
        local along = side * flipSide + ahead * flipAhead
        side, ahead = side - flipSide * along, ahead - flipAhead * along
    end

    local released = math.abs(side) < STEER_DEADZONE and math.abs(ahead) < STEER_DEADZONE
    if rollLocked then
        if released then rollLocked = false end
        released = true
    end

    if released then
        -- Let go, an air roll's spin dies down. A flip slows down by itself in `spinFlip`.
        if airSpin and not flipping then
            airSpin = airSpin * math.max(1.0 - AIR_ROLL.damping * frameTime, 0.0)
            setSpin(vehicle, airSpin)
            if #airSpin < SPIN_STOP or HasEntityCollidedWithAnything(vehicle) then airSpin = nil end
        end
        return
    end

    local forward, right = GetEntityMatrix(vehicle)
    local axis = right * -ahead + forward * side
    local direction = norm(axis)
    -- An air roll from no flip starts from still, the spin it builds is then its own.
    local rotation = airSpin or vec3(0.0, 0.0, 0.0)
    local spin = rotation + axis * (AIR_ROLL.acceleration * scale * frameTime)

    -- Only the part this frame added beyond the cap is taken off again.
    local limit = math.max(AIR_ROLL.maxSpeed * scale, rotation.x * direction.x + rotation.y * direction.y + rotation.z * direction.z)
    local along = spin.x * direction.x + spin.y * direction.y + spin.z * direction.z
    if along > limit then
        spin -= direction * (along - limit)
    end
    airSpin = spin
    setSpin(vehicle, spin)
end

--- Grip on the ground. Normally the car cancels its sideways sliding so turns don't drift.
--- While shift is held it superslides instead: much less grip so the car slides out, and it
--- turns in sharper with the steering.
---@param vehicle integer
---@param velocity vector3
---@param contact WheelContact
---@param frameTime number
---@return vector3
local function applyGrip(vehicle, velocity, contact, frameTime)
    if contact ~= 'all' then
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
        setBoostSound(0, false)
        flipping, airSpin, rightingUntil = false, nil, 0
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
        setBoostSound(0, false)
        if GetHasRocketBoost(vehicle) and IsVehicleRocketBoostActive(vehicle) then
            SetVehicleRocketBoostActive(vehicle, false)
        end
        return
    end

    -- In the air only the script turns the car, the game's own air control would spin it back.
    -- A tilted car on some wheels rolls with A and D instead of steering. The disabled keys
    -- still read for the dodge and air roll.
    local contact = wheelContact(vehicle)
    local disabled = contact == 'none' and AIR_CONTROLS or contact == 'some' and isTilted(vehicle) and STEER_CONTROLS or nil
    if disabled then
        for i = 1, #disabled do
            DisableControlAction(0, disabled[i], true)
        end
    end

    -- Landing ends the double jump's window, after the grace a jump's own takeoff does not.
    if contact ~= 'none' then
        canDoubleJump = false
    end

    local frameTime = GetFrameTime()
    spinFlip(vehicle, contact, frameTime)
    rightCar(vehicle, contact)
    airRoll(vehicle, contact, frameTime)
    local velocity = applyGrip(vehicle, GetEntityVelocity(vehicle), contact, frameTime)

    if IsDisabledControlJustPressed(0, INPUT_VEH_AIM) then
        local jumped = jump(vehicle, velocity, contact)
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

--- Triangles of the painted pitch markings in world space, three points each, built once.
---@type vector3[][]
local markings = {}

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
    markings[#markings + 1] = { a, c, b }
    markings[#markings + 1] = { a, d, c }
end

--- A painted arc around a field point, angles in radians from the field's length.
---@param centre vector2
---@param radius number
---@param from number
---@param to number
local function paintArc(centre, radius, from, to)
    local steps = math.max(math.ceil(math.abs(to - from) / ARC_STEP), 1)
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
    local steps = 12
    for i = 1, steps do
        local a, b = math.pi * 2 * (i - 1) / steps, math.pi * 2 * i / steps
        local p = centre + vec2(math.cos(a), math.sin(a)) * SPOT_RADIUS
        local q = centre + vec2(math.cos(b), math.sin(b)) * SPOT_RADIUS
        markings[#markings + 1] = { middle, toWorld(q.x, q.y, LINE_HEIGHT), toWorld(p.x, p.y, LINE_HEIGHT) }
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

--- The painted pitch markings on the turf.
local function drawField()
    local r, g, b = FIELD_LINE_RGB[1], FIELD_LINE_RGB[2], FIELD_LINE_RGB[3]
    for i = 1, #markings do
        local tri = markings[i]
        local p, q, s = tri[1], tri[2], tri[3]
        DrawPoly(p.x, p.y, p.z, q.x, q.y, q.z, s.x, s.y, s.z, r, g, b, 255)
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

-- The arena is a scripted ymap, loaded once at start so it is there before any car spawns.
-- Out over the sea, it only streams in for players near it.
RequestIpl(FIELD.ipl)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= lib.cache.resource then return end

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
