local Config = require('addons.tron.config.shared')
local state = require('addons.tron.client.state')
local hud = core.hud
local ui = lib.ui

local TRON <const> = Config.Tron
local COLORS <const> = TRON.colors
local INPUT_VEH_HORN <const> = 86
local SUDDEN_DEATH_RGB <const> = { 255, 60, 60 }
local TEXTS <const> = {
    suddenDeath = lib.locale('tron.hud_sudden_death'),
    time = lib.locale('tron.hud_time'),
}

---@class TronBar
---@field title string
---@field value string
---@field rgb integer[]

---@type TronBar[] every rider's lives, built when the state changes instead of every frame
local bars = {}
---@type InstructionalButton[]?
local hopButtons

local matchHud = {}

function matchHud.rebuild()
    local list, lives = {}, state.lives
    for serverId, color in pairs(state.riders --[[@as table<integer, integer>]]) do
        local name = GetPlayerName(GetPlayerFromServerId(serverId))
        list[#list + 1] = { title = name, value = lib.locale('tron.hud_lives', lives[serverId] or 0), rgb = COLORS[color].rgb }
    end
    bars = list
end

---@param riding boolean
function matchHud.draw(riding)
    if not state.running then return end

    local endsAt = state.endsAt
    if state.zoneStart then
        ui.timerBar(1, TEXTS.suddenDeath, '', SUDDEN_DEATH_RGB)
    elseif endsAt then
        local left = endsAt - GetGameTimer()
        ui.timerBar(1, TEXTS.time, hud.formatTime(left))
        ui.timerWarning('tron', left)
    end

    for i = 1, #bars do
        local bar = bars[i]
        ui.timerBar(i + 1, bar.title, bar.value, bar.rgb)
    end

    if state.hasHop and riding then
        hopButtons = hopButtons or { { control = INPUT_VEH_HORN, label = lib.locale('tron.button_hop') } }
        ui.instructional(hopButtons)
    end
end

function matchHud.reset()
    bars = {}
end

return matchHud
