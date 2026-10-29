local Config = require('shared.config')
local field = require('shared.rocketleague')
local hud = require('client.nativehud')
local sounds = require('client.ui.sounds')
local effects = require('client.ui.effects')

local FIELD <const> = Config.RocketLeague
local TEAMS <const> = FIELD.teams
local BOOST <const> = FIELD.boost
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
local FLAG_FLY_THROUGH_WINDSCREEN <const> = 32
local NITROUS_OFFSET <const> = vec3(0.0, -2.3, 0.2)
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
---@type integer? the ball entity this client last set up after taking it over
local controlledBall

local function reset()
    inGame, running, overtime, endsAt, stoppedTime, ballNetId, scores, boost, controlledBall = false, false, false, nil, nil, nil, { a = 0, b = 0 }, BOOST.max, nil
    SetPedConfigFlag(lib.cache.ped, FLAG_FLY_THROUGH_WINDSCREEN, true)
end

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

    -- The bomb ball explosion where the ball went in, in the scoring team's colour.
    local ball = ballNetId and NetworkDoesEntityExistWithNetworkId(ballNetId) and NetworkGetEntityFromNetworkId(ballNetId) or 0
    local sign = payload.team == 'a' and 1 or -1
    local coords = ball ~= 0 and GetEntityCoords(ball) or field.toWorld(sign * (HALF_LENGTH + FIELD.goalDepth / 2), 0.0, FIELD.goalHeight / 2)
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

---@type integer? looped nitrous effect while boosting
local nitrous
local nitrousWanted = false

--- Nitrous flames behind the car while it boosts, seen by every player.
---@param vehicle integer
---@param on boolean
local function setNitrous(vehicle, on)
    if on == nitrousWanted then return end
    nitrousWanted = on

    if not on then
        if nitrous then
            effects.stop(nitrous)
            nitrous = nil
        end
        return
    end

    CreateThread(function()
        local handle = effects.attach('nitrous', vehicle, NITROUS_OFFSET)
        if handle and not nitrousWanted then
            effects.stop(handle)
            return
        end
        nitrous = handle
    end)
end

--- Boost on attack, jump on the horn, no getting out and a car that does not break.
local function controlCar()
    DisableControlAction(0, INPUT_VEH_EXIT, true)
    DisableControlAction(0, INPUT_VEH_ATTACK, true)
    DisableControlAction(0, INPUT_VEH_ATTACK2, true)
    DisableControlAction(0, INPUT_VEH_HORN, true)

    local ped = lib.cache.ped
    SetPedConfigFlag(ped, FLAG_FLY_THROUGH_WINDSCREEN, false)

    local vehicle = GetVehiclePedIsIn(ped, false)
    if vehicle == 0 or IsEntityDead(ped) then return end
    SetEntityInvincible(vehicle, true)

    local frameTime = GetFrameTime()
    local velocity = GetEntityVelocity(vehicle)

    if IsDisabledControlJustPressed(0, INPUT_VEH_HORN) and IsVehicleOnAllWheels(vehicle) then
        sounds.play('hop')
        velocity = vec3(velocity.x, velocity.y, velocity.z + FIELD.jumpVelocity)
        SetEntityVelocity(vehicle, velocity.x, velocity.y, velocity.z)
    end

    local boosting = IsDisabledControlPressed(0, INPUT_VEH_ATTACK) and boost > 0
    setNitrous(vehicle, boosting)

    if boosting then
        if IsDisabledControlJustPressed(0, INPUT_VEH_ATTACK) then
            sounds.play('boost')
        end
        boost = math.max(boost - BOOST.drain * frameTime, 0)
        local forward = GetEntityForwardVector(vehicle)
        if velocity.x * forward.x + velocity.y * forward.y + velocity.z * forward.z < BOOST.maxSpeed then
            -- Added to the velocity, so gravity still pulls a boosting car down.
            velocity += forward * (BOOST.acceleration * frameTime)
            SetEntityVelocity(vehicle, velocity.x, velocity.y, velocity.z)
        end
    else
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

---@param ms number
---@return string
local function formatTime(ms)
    local seconds = math.max(math.ceil(ms / 1000), 0)
    return ('%02d:%02d'):format(seconds // 60, seconds % 60)
end

--- GTA Online style timer bars: time or overtime at the bottom, boost, then both scores.
local function drawHud()
    if overtime then
        hud.timerBar(1, lib.locale('rocketleague.hud_overtime'), '', OVERTIME_RGB)
    else
        local left = endsAt and endsAt - GetGameTimer() or stoppedTime
        hud.timerBar(1, lib.locale('rocketleague.hud_time'), left and formatTime(left) or '--:--')
        if endsAt then
            sounds.timerWarning('rocketleague', endsAt - GetGameTimer())
        end
    end

    hud.timerBar(2, lib.locale('rocketleague.hud_boost'), ('%d%%'):format(math.floor(boost / BOOST.max * 100)))
    hud.timerBar(3, TEAMS.b.label:upper(), tostring(scores.b or 0), TEAMS.b.rgb)
    hud.timerBar(4, TEAMS.a.label:upper(), tostring(scores.a or 0), TEAMS.a.rgb)

    hud.instructional({
        { control = INPUT_VEH_ATTACK, label = lib.locale('rocketleague.button_boost') },
        { control = INPUT_VEH_HORN, label = lib.locale('rocketleague.button_jump') },
    })
end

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
            end
            controlCar()
            Wait(0)
        end
    end
end)
