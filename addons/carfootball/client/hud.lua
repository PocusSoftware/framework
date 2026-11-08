local config = require('addons.carfootball.config.shared')
local state = require('addons.carfootball.client.state')
local hud = core.hud
local ui = lib.ui

local FIELD <const> = config.CarFootball
local TEAMS <const> = FIELD.teams
local TEAM_TITLES <const> = { a = lib.locale('carfootball.teams.a'):upper(), b = lib.locale('carfootball.teams.b'):upper() }
local BOOST <const> = FIELD.boost
local VEHICLES <const> = FIELD.vehicles
local WARNING_RGB <const> = { 255, 60, 60 }

local INPUT_VEH_AIM <const> = 68
local INPUT_VEH_ATTACK <const> = 69
local INPUT_SPRINT <const> = 21
local INPUT_CELLPHONE_LEFT <const> = 174
local INPUT_CELLPHONE_RIGHT <const> = 175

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

local matchHud = {}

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
    local percent = math.floor(state.boost / BOOST.max * 100)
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

function matchHud.drawMatch()
    if state.overtime then
        ui.timerBar(1, getHudTitle('carfootball.hud_overtime'), '', WARNING_RGB)
    else
        local endsAt = state.endsAt
        local left = endsAt and endsAt - GetGameTimer() or state.stoppedTime
        ui.timerBar(1, getHudTitle('carfootball.hud_time'), left and hud.formatTime(left) or '--:--')
        if endsAt then
            ui.timerWarning('carfootball', endsAt - GetGameTimer())
        end
    end

    local cooldownLeft = state.boostCooldownUntil - GetGameTimer()
    if cooldownLeft > 0 then
        ui.timerBar(2, getHudTitle('carfootball.hud_boost_cooldown'), hud.formatTime(cooldownLeft), WARNING_RGB)
    else
        ui.timerBar(2, getHudTitle('carfootball.hud_boost'), getBoostText())
    end
    local scores = state.scores
    ui.timerBar(3, TEAM_TITLES.b, getScoreText(scores.b), TEAMS.b.rgb)
    ui.timerBar(4, TEAM_TITLES.a, getScoreText(scores.a), TEAMS.a.rgb)

    driveButtons = driveButtons or {
        { control = INPUT_VEH_ATTACK, label = lib.locale('carfootball.button_boost') },
        { control = INPUT_VEH_AIM, label = lib.locale('carfootball.button_jump') },
        { control = INPUT_SPRINT, label = lib.locale('carfootball.button_slide') },
    }
    ui.instructional(driveButtons)
end

function matchHud.drawVehicleSelection()
    if lib.cache.game?.state ~= 'lobby' then return end

    local step = IsControlJustPressed(0, INPUT_CELLPHONE_RIGHT) and 1 or IsControlJustPressed(0, INPUT_CELLPHONE_LEFT) and -1 or 0
    if step ~= 0 then
        lib.sounds.play('navLeftRight')
        lib.emitServer(lib.SERVER_EVENT.ROCKET_VEHICLE_PICKED, { index = (state.vehicleIndex - 1 + step) % #VEHICLES + 1 })
    end

    ui.timerBar(2, getHudTitle('carfootball.hud_vehicle'), VEHICLES[state.vehicleIndex].label)
    pickButtons = pickButtons or {
        { control = INPUT_CELLPHONE_LEFT, label = '' },
        { control = INPUT_CELLPHONE_RIGHT, label = lib.locale('carfootball.button_vehicle') },
    }
    ui.instructional(pickButtons)
end

return matchHud
