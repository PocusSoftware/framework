local Config = require('shared.config')
local field = require('shared.rocketleague')
local hud = require('client.nativehud')
local sounds = require('client.ui.sounds')
local effects = require('client.ui.effects')

local FIELD <const> = Config.RocketLeague
local TEAMS <const> = FIELD.teams
local TEAM_TITLES <const> = { a = TEAMS.a.label:upper(), b = TEAMS.b.label:upper() }
local BOOST <const> = FIELD.boost
local ARENA <const> = FIELD.arena
local MAX_ARENA_BLOCKS <const> = 600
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
local LINE_HEIGHT <const> = 0.1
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
local MOD_TURBO <const> = 18
local MOD_XENON <const> = 22
local DODGE_DEADZONE <const> = 0.3
local STEER_DEADZONE <const> = 0.1
local AIR_ROLL <const> = FIELD.airRoll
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
---@type integer index into `RocketLeague.vehicles` the game plays with
local vehicleIndex = 1
---@type integer? the own car, once tuned
local tunedVehicle
---@type number game timer of the last jump off the ground
local jumpedAt = 0
local canDoubleJump = false
---@type boolean whether a double jump flip is still slowing down in the air
local flipping = false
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
        sounds.play('kickoff')
        effects.burst('appear', field.toWorld(0.0, 0.0, BALL_DROP_HEIGHT))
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
    sounds.play('goal')

    -- The ball pops where it went in: the server removed it, the bomb ball explosion and
    -- confetti in the scoring team's colour take its place.
    local sign = payload.team == 'a' and 1 or -1
    local coords = payload.coords or field.toWorld(sign * (HALF_LENGTH + FIELD.goalDepth / 2), 0.0, FIELD.goalHeight / 2)
    sounds.play('ballPop')
    ShakeGameplayCam('SMALL_EXPLOSION_SHAKE', 0.4)
    local rgb = TEAMS[payload.team]?.rgb
    effects.burst('goal', coords)
    effects.burst('confetti', coords, rgb)
    local colour = TEAMS[payload.team]?.hudColour or hud.HUD_COLOURS.white
    hud.midsized(lib.locale('rocketleague.goal_title'), lib.locale(own and 'rocketleague.goal_own' or 'rocketleague.goal_other', teamLabel(payload.team)), colour, SHARD_DURATION)
end)

lib.onClient(lib.CLIENT_EVENT.ROCKET_OVERTIME, function()
    sounds.play('periodOver')
    hud.midsized(lib.locale('rocketleague.overtime_title'), lib.locale('rocketleague.overtime'), hud.HUD_COLOURS.red, SHARD_DURATION)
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

--- Bounces the ball off the invisible side and end walls, the goal mouths stay open.
---@param ball integer
local function bounceOffWalls(ball)
    local along, side, height = field.toField(GetEntityCoords(ball))
    local velocity = GetEntityVelocity(ball)
    local forward, right = field.FORWARD, field.RIGHT
    local va = velocity.x * forward.x + velocity.y * forward.y
    local vs = velocity.x * right.x + velocity.y * right.y
    local bounced = false

    if math.abs(side) > HALF_WIDTH and vs * side > 0 then
        vs, bounced = -vs, true
    end

    local inGoalMouth = math.abs(side) < HALF_GOAL and height < FIELD.goalHeight
    local pastLine = math.abs(along) > (inGoalMouth and GOAL_BACK or HALF_LENGTH)
    if pastLine and va * along > 0 then
        va, bounced = -va, true
    end

    if bounced then
        local flat = forward * va + right * vs
        SetEntityVelocity(ball, flat.x, flat.y, velocity.z)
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

    bounceOffWalls(ball)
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
            effects.stop(flames[i])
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
                started[#started + 1] = effects.attach('nitrous', vehicle, offset)
            end
        end
        if #started == 0 then
            started[1] = effects.attach('nitrous', vehicle, FLAMES_OFFSET)
        end

        if id ~= flamesId then
            for i = 1, #started do
                effects.stop(started[i])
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

--- Jump off the ground, then a second jump in the air. With a direction held the second one
--- is a dodge that way and spins the car with it: W a front flip, S a back flip, A and D a
--- barrel roll to that side. The spin starts at `flipSpeed` and slows down by itself, see
--- `spinFlip`. A jump while capsized rolls the car back onto its wheels instead.
---@param vehicle integer
---@param velocity vector3
---@return vector3
local function jump(vehicle, velocity)
    local now = GetGameTimer()

    if isCapsized(vehicle) then
        local forward, right = GetEntityMatrix(vehicle)
        -- Rolling around forward moves the up vector toward right, so roll toward world up.
        local spin = forward * ((right.z >= 0 and 1 or -1) * UPRIGHT.spin)
        flipping, airSpin = false, nil
        setSpin(vehicle, spin)
        sounds.play('hop')
        return vec3(velocity.x, velocity.y, math.max(velocity.z, 0.0) + UPRIGHT.lift)
    end

    if IsVehicleOnAllWheels(vehicle) then
        jumpedAt, canDoubleJump = now, true
        sounds.play('hop')
        return vec3(velocity.x, velocity.y, velocity.z + FIELD.jumpVelocity)
    end

    if not canDoubleJump or now - jumpedAt > DOUBLE_JUMP_WINDOW then
        return velocity
    end
    canDoubleJump = false
    sounds.play('hop')

    local side = GetDisabledControlNormal(0, INPUT_VEH_MOVE_LR)
    local ahead = GetDisabledControlNormal(0, INPUT_VEH_ACCELERATE) - GetDisabledControlNormal(0, INPUT_VEH_BRAKE)
    if math.abs(side) < DODGE_DEADZONE and math.abs(ahead) < DODGE_DEADZONE then
        return vec3(velocity.x, velocity.y, math.max(velocity.z, 0.0) + FIELD.jumpVelocity)
    end

    local forward, right = GetEntityMatrix(vehicle)
    local flat = norm(vec3(forward.x * ahead + right.x * side, forward.y * ahead + right.y * side, 0.0))

    -- Spinning around -right tips the nose down, around forward drops the right side.
    local spin = norm(right * -ahead + forward * side) * FIELD.flipSpeed
    setSpin(vehicle, spin)
    flipping, airSpin = true, spin

    return velocity + flat * FIELD.dodgeVelocity + vec3(0.0, 0.0, FIELD.jumpVelocity / 2)
end

--- Slows a flip's spin down in the air. It ends once the car is back on its wheels, landing
--- does not stop the spin, the wheels and physics take over.
---@param vehicle integer
---@param frameTime number
local function spinFlip(vehicle, frameTime)
    if not flipping or airSpin == nil then return end

    -- Hitting the ground, a wall or the ball hands the spin back to the game's physics.
    if IsVehicleOnAllWheels(vehicle) or HasEntityCollidedWithAnything(vehicle) then
        flipping, airSpin = false, nil
        return
    end

    airSpin = airSpin * math.max(1.0 - FIELD.flipDamping * frameTime, 0.0)
    if #airSpin < SPIN_STOP then
        flipping, airSpin = false, nil
        return
    end
    setSpin(vehicle, airSpin)
end

--- W, S, A and D spin the car in the air: W tips the nose down, S lifts it, A rolls left, D
--- rolls right. The spin builds up slowly and is capped at `airRoll.maxSpeed` around the held
--- direction, a faster spin from a dodge is never cut down.
---@param vehicle integer
---@param frameTime number
local function airRoll(vehicle, frameTime)
    if IsVehicleOnAllWheels(vehicle) or isCapsized(vehicle) then
        if not flipping then airSpin = nil end
        return
    end

    local side = GetDisabledControlNormal(0, INPUT_VEH_MOVE_LR)
    local ahead = GetDisabledControlNormal(0, INPUT_VEH_ACCELERATE) - GetDisabledControlNormal(0, INPUT_VEH_BRAKE)
    if math.abs(side) < STEER_DEADZONE and math.abs(ahead) < STEER_DEADZONE then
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
    local spin = rotation + axis * (AIR_ROLL.acceleration * frameTime)

    -- Only the part this frame added beyond the cap is taken off again.
    local limit = math.max(AIR_ROLL.maxSpeed, rotation.x * direction.x + rotation.y * direction.y + rotation.z * direction.z)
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
        setBoostSound(0, false)
        flipping, airSpin = false, nil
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
        return
    end

    -- In the air only the script turns the car, the game's own air control would spin it back.
    -- The disabled keys still read for the dodge and air roll.
    if not IsVehicleOnAllWheels(vehicle) then
        for i = 1, #AIR_CONTROLS do
            DisableControlAction(0, AIR_CONTROLS[i], true)
        end
    end

    local frameTime = GetFrameTime()
    spinFlip(vehicle, frameTime)
    airRoll(vehicle, frameTime)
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
    setFlames(vehicle, boosting)
    setBoostSound(vehicle, boosting)

    if boosting then
        boost = math.max(boost - BOOST.drain * frameTime, 0)
        if boost == 0 then
            boostCooldownUntil = GetGameTimer() + BOOST.cooldown * 1000
            sounds.play('back')
        end
        local forward = GetEntityForwardVector(vehicle)
        if velocity.x * forward.x + velocity.y * forward.y + velocity.z * forward.z < BOOST.maxSpeed then
            -- Added to the velocity, so gravity still pulls a boosting car down.
            velocity += forward * (BOOST.acceleration * frameTime)
            SetEntityVelocity(vehicle, velocity.x, velocity.y, velocity.z)
        end
    elseif not cooling then
        boost = math.min(boost + BOOST.regen * frameTime, BOOST.max)
    end
end

---@param a vector3
---@param b vector3
---@param rgb integer[]
local function line(a, b, rgb)
    DrawLine(a.x, a.y, a.z, b.x, b.y, b.z, rgb[1], rgb[2], rgb[3], 255)
end

--- The goal frames in their team's colour and the field's outline on the ground.
local function drawField()
    local toWorld = field.toWorld
    for team, sign in pairs({ a = -1, b = 1 }) do
        local rgb = TEAMS[team].rgb
        local lineAt, backAt, top = sign * HALF_LENGTH, sign * GOAL_BACK, FIELD.goalHeight
        for _, side in ipairs({ -HALF_GOAL, HALF_GOAL }) do
            line(toWorld(lineAt, side, 0.0), toWorld(lineAt, side, top), rgb)
            line(toWorld(lineAt, side, top), toWorld(backAt, side, top), rgb)
            line(toWorld(backAt, side, 0.0), toWorld(backAt, side, top), rgb)
        end
        line(toWorld(lineAt, -HALF_GOAL, top), toWorld(lineAt, HALF_GOAL, top), rgb)
        line(toWorld(backAt, -HALF_GOAL, top), toWorld(backAt, HALF_GOAL, top), rgb)
    end

    local corners = {
        toWorld(-HALF_LENGTH, -HALF_WIDTH, LINE_HEIGHT),
        toWorld(HALF_LENGTH, -HALF_WIDTH, LINE_HEIGHT),
        toWorld(HALF_LENGTH, HALF_WIDTH, LINE_HEIGHT),
        toWorld(-HALF_LENGTH, HALF_WIDTH, LINE_HEIGHT),
    }
    for i = 1, #corners do
        line(corners[i], corners[i % #corners + 1], FIELD_LINE_RGB)
    end
    line(toWorld(0.0, -HALF_WIDTH, LINE_HEIGHT), toWorld(0.0, HALF_WIDTH, LINE_HEIGHT), FIELD_LINE_RGB)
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
        hud.timerBar(1, lib.locale('rocketleague.hud_overtime'), '', OVERTIME_RGB)
    else
        local left = endsAt and endsAt - GetGameTimer() or stoppedTime
        hud.timerBar(1, lib.locale('rocketleague.hud_time'), left and hud.formatTime(left) or '--:--')
        if endsAt then
            sounds.timerWarning('rocketleague', endsAt - GetGameTimer())
        end
    end

    local cooldownLeft = boostCooldownUntil - GetGameTimer()
    if cooldownLeft > 0 then
        hud.timerBar(2, lib.locale('rocketleague.hud_boost_cooldown'), hud.formatTime(cooldownLeft), COOLDOWN_RGB)
    else
        local percent = math.floor(boost / BOOST.max * 100)
        local boostText = boostTexts[percent]
        if boostText == nil then
            boostText = ('%d%%'):format(percent)
            boostTexts[percent] = boostText
        end
        hud.timerBar(2, lib.locale('rocketleague.hud_boost'), boostText)
    end
    hud.timerBar(3, TEAM_TITLES.b, tostring(scores.b or 0), TEAMS.b.rgb)
    hud.timerBar(4, TEAM_TITLES.a, tostring(scores.a or 0), TEAMS.a.rgb)

    driveButtons = driveButtons or {
        { control = INPUT_VEH_ATTACK, label = lib.locale('rocketleague.button_boost') },
        { control = INPUT_VEH_AIM, label = lib.locale('rocketleague.button_jump') },
        { control = INPUT_SPRINT, label = lib.locale('rocketleague.button_slide') },
    }
    hud.instructional(driveButtons)
end

--- In the lobby, left and right pick the car everyone plays with.
local function drawVehiclePick()
    if lib.cache.game?.state ~= 'lobby' then return end

    local step = IsControlJustPressed(0, INPUT_CELLPHONE_RIGHT) and 1 or IsControlJustPressed(0, INPUT_CELLPHONE_LEFT) and -1 or 0
    if step ~= 0 then
        sounds.play('navLeftRight')
        lib.emitServer(lib.SERVER_EVENT.ROCKET_VEHICLE_PICKED, { index = (vehicleIndex - 1 + step) % #VEHICLES + 1 })
    end

    hud.timerBar(2, lib.locale('rocketleague.hud_vehicle'), VEHICLES[vehicleIndex].label)
    pickButtons = pickButtons or {
        { control = INPUT_CELLPHONE_LEFT, label = '' },
        { control = INPUT_CELLPHONE_RIGHT, label = lib.locale('rocketleague.button_vehicle') },
    }
    hud.instructional(pickButtons)
end

---@type integer[] the stadium's blocks, built once on this client
local arenaBlocks = {}

---@param name string
---@return integer? model, vector3 min, vector3 max
local function loadBlock(name)
    local model = joaat(name) & 0xFFFFFFFF
    if not IsModelInCdimage(model) then
        print(('rocketleague arena model %s does not exist'):format(name))
        return nil, vec3(0.0, 0.0, 0.0), vec3(0.0, 0.0, 0.0)
    end

    RequestModel(model)
    while not HasModelLoaded(model) do
        Wait(0)
    end
    local min, max = GetModelDimensions(model)
    return model, min, max
end

--- Fills a box in field coordinates with blocks of `name` on a grid of the block's size,
--- turned with the field. `skip` leaves out a block by its middle, e.g. a goal mouth.
---@param name string
---@param along number[] from, to
---@param side number[] from, to
---@param height number[] from, to
---@param skip (fun(along: number, side: number, height: number): boolean)?
local function fillBlocks(name, along, side, height, skip)
    local model, min, max = loadBlock(name)
    if model == nil then return end

    local size = max - min
    local middle = (min + max) / 2
    local heading = FIELD.center.w
    local alongSteps = math.ceil((along[2] - along[1]) / size.y)
    local sideSteps = math.ceil((side[2] - side[1]) / size.x)
    local heightSteps = math.ceil((height[2] - height[1]) / size.z)

    for i = 0, alongSteps - 1 do
        for j = 0, sideSteps - 1 do
            for k = 0, heightSteps - 1 do
                local a = along[1] + (i + 0.5) * size.y
                local b = side[1] + (j + 0.5) * size.x
                local c = height[1] + (k + 0.5) * size.z
                if #arenaBlocks < MAX_ARENA_BLOCKS and not (skip and skip(a, b, c)) then
                    -- Placed by the model's middle, its origin may sit anywhere in it.
                    local point = field.toWorld(a, b, c) - vec3(field.RIGHT.x * middle.x + field.FORWARD.x * middle.y, field.RIGHT.y * middle.x + field.FORWARD.y * middle.y, middle.z)
                    local block = CreateObjectNoOffset(model, point.x, point.y, point.z, false, false, false)
                    SetEntityHeading(block, heading)
                    FreezeEntityPosition(block, true)
                    SetObjectTextureVariation(block, ARENA.tints[(i + j + k) % #ARENA.tints + 1])
                    arenaBlocks[#arenaBlocks + 1] = block
                end
            end
        end
    end
    SetModelAsNoLongerNeeded(model)
end

--- The stadium: a floor with its top at the field's height, walls around it, and both goals
--- as open pockets in the end walls.
local function buildArena()
    local wallModel = ARENA.wallModel
    local _, wallMin, wallMax = loadBlock(wallModel)
    local thickness = math.max(wallMax.x - wallMin.x, 0.5)
    local depth = math.max(wallMax.y - wallMin.y, 0.5)
    local top = ARENA.wallHeight

    -- One layer of floor blocks, their top flush with the field.
    local _, floorMin, floorMax = loadBlock(ARENA.floorModel)
    local floorThickness = math.max(floorMax.z - floorMin.z, 0.5)
    fillBlocks(ARENA.floorModel, { -GOAL_BACK, GOAL_BACK }, { -HALF_WIDTH, HALF_WIDTH }, { -floorThickness, 0.0 })

    -- Side walls the whole length, back walls behind the goals the whole width.
    for _, sign in ipairs({ -1, 1 }) do
        local sideFrom = sign > 0 and HALF_WIDTH or -HALF_WIDTH - thickness
        fillBlocks(wallModel, { -GOAL_BACK - depth, GOAL_BACK + depth }, { sideFrom, sideFrom + thickness }, { 0.0, top })

        local alongFrom = sign > 0 and GOAL_BACK or -GOAL_BACK - depth
        fillBlocks(wallModel, { alongFrom, alongFrom + depth }, { -HALF_WIDTH, HALF_WIDTH }, { 0.0, top })

        -- Between the goal line and the back wall: solid but for the goal mouth.
        local lineFrom = sign > 0 and HALF_LENGTH or -GOAL_BACK
        fillBlocks(wallModel, { lineFrom, lineFrom + FIELD.goalDepth }, { -HALF_WIDTH, HALF_WIDTH }, { 0.0, top }, function(_, b, c)
            return math.abs(b) < HALF_GOAL and c < FIELD.goalHeight
        end)
    end
end

CreateThread(buildArena)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= lib.cache.resource then return end

    for i = 1, #arenaBlocks do
        if DoesEntityExist(arenaBlocks[i]) then
            DeleteEntity(arenaBlocks[i])
        end
    end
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
