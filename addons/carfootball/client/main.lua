local config = require('addons.carfootball.config.shared')
local field = require('addons.carfootball.shared.field')
local state = require('addons.carfootball.client.state')
local effects = require('addons.carfootball.client.effects')
local ball = require('addons.carfootball.client.ball')
local aerial = require('addons.carfootball.client.aerial')
local vehicleControls = require('addons.carfootball.client.vehicle')
local matchHud = require('addons.carfootball.client.hud')
local drawMatch, drawVehicleSelection = matchHud.drawMatch, matchHud.drawVehicleSelection
local updateBallOwnership = ball.updateOwnership
local updateVehicleControls = vehicleControls.update
local hud = core.hud
local ui = lib.ui

lib.sounds.register({
    hop = { name = 'Use_Bunnyhop', set = 'DLC_Biker_DL_Sounds' },
    goal = { name = 'Score_Goal', set = 'DLC_AW_BB_Sounds' },
    ballPop = { name = 'Bomb_Ball_Explode', set = 'DLC_AW_BB_Sounds' },
    kickoff = { name = 'Period_Start', set = 'DLC_AW_BB_Sounds' },
    periodOver = { name = 'Period_Over', set = 'DLC_AW_BB_Sounds' },
})

local FIELD <const> = config.CarFootball
local TEAMS <const> = FIELD.teams
local BOOST <const> = FIELD.boost
local HALF_LENGTH <const> = field.HALF_LENGTH
local BALL_DROP_HEIGHT <const> = 2.0
local SHARD_DURATION <const> = 4000
local FLAG_FLY_THROUGH_WINDSCREEN <const> = 32

local function resetMatch()
    state.inGame, state.running, state.overtime, state.endsAt, state.stoppedTime, state.ballNetId = false, false, false, nil, nil, nil
    state.scores, state.boost, state.boostCooldownUntil, state.vehicleIndex = { a = 0, b = 0 }, BOOST.max, 0, 1
    ball.reset()
    vehicleControls.reset()
    aerial.stop()
    aerial.clearDoubleJump()
    effects.stopAll()
    SetPedConfigFlag(lib.cache.ped, FLAG_FLY_THROUGH_WINDSCREEN, true)
end

local function lockSeatbelt()
    if state.inGame then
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

lib.onCache('spawned', function(spawned)
    if spawned and state.inGame then
        state.boost, state.boostCooldownUntil = BOOST.max, 0
        aerial.clearDoubleJump()
    end
end)

local startLoop

lib.onClient(lib.CLIENT_EVENT.ROCKET_STATE, function(payload)
    if payload.scores == nil then
        resetMatch()
        return
    end

    if payload.ball and payload.ball ~= state.ballNetId and not IsModelInCdimage(ball.HASH) then
        print(('carfootball: ball model %s does not exist, change CarFootball.ball'):format(FIELD.ball))
    end

    if payload.ball and state.ballNetId == nil then
        lib.sounds.play('kickoff')
        ui.effect('appear', field.toWorld(0.0, 0.0, BALL_DROP_HEIGHT))
    end

    state.inGame, state.running, state.overtime = true, payload.running == true, payload.overtime == true
    state.ballNetId = payload.ball
    state.scores = payload.scores
    state.vehicleIndex = payload.vehicle or state.vehicleIndex
    state.endsAt = state.ballNetId and payload.timeLeft and GetGameTimer() + payload.timeLeft or nil
    state.stoppedTime = not state.ballNetId and payload.timeLeft or nil
    lockSeatbelt()
    startLoop()
end)

lib.onClient(lib.CLIENT_EVENT.ROCKET_GOAL_SCORED, function(payload)
    local team = payload.team
    local sign = team == 'a' and 1 or -1
    local coords = payload.coords or field.toWorld(sign * (HALF_LENGTH + FIELD.goalDepth / 2), 0.0, FIELD.goalHeight / 2)
    local key = team == lib.cache.gameTeam and 'carfootball.goal_own' or 'carfootball.goal_other'

    lib.sounds.play('goal')
    lib.sounds.play('ballPop')
    ShakeGameplayCam('SMALL_EXPLOSION_SHAKE', 0.4)
    ui.effect('goal', coords)
    ui.effect('confetti', coords, TEAMS[team]?.rgb)
    ui.midsized(lib.locale('carfootball.goal_title'), lib.locale(key, getTeamLabel(team)), TEAMS[team]?.hudColour or hud.HUD_COLOURS.white, SHARD_DURATION)
end)

lib.onClient(lib.CLIENT_EVENT.ROCKET_OVERTIME_STARTED, function()
    lib.sounds.play('periodOver')
    ui.midsized(lib.locale('carfootball.overtime_title'), lib.locale('carfootball.overtime'), hud.HUD_COLOURS.red, SHARD_DURATION)
end)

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

    effects.stopAll()
    RemoveIpl(FIELD.ipl)
end)

startLoop = lib.activeLoop(function() return state.inGame end, function()
    if state.running then
        drawMatch()
        updateBallOwnership()
    else
        drawVehicleSelection()
    end
    updateVehicleControls()
end)
