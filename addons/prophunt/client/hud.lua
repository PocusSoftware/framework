local state = require('addons.prophunt.client.state')
local util = require('addons.prophunt.client.util')
local hud = core.hud
local ui = lib.ui

local TEXTS <const> = {
    hide = lib.locale('prophunt.hud_hide'),
    time = lib.locale('prophunt.hud_time'),
    blindTitle = lib.locale('prophunt.blind_title'),
    blind = lib.locale('prophunt.blind'),
}

---@class ProphuntBar
---@field title string
---@field value string

---@type ProphuntBar[] round, props left and every player's wins, built when the state changes
local bars = {}

local roundHud = {}

---@param text string
---@param y number
---@param scale number
local function drawCentredText(text, y, scale)
    SetTextScale(scale, scale)
    SetTextCentre(true)
    SetTextOutline()
    BeginTextCommandDisplayText('STRING')
    AddTextComponentSubstringPlayerName(text)
    EndTextCommandDisplayText(0.5, y)
end

---@param now integer
function roundHud.drawBlindHint(now)
    DrawRect(0.5, 0.5, 1.0, 1.0, 0, 0, 0, 255)
    drawCentredText(TEXTS.blindTitle, 0.4, 0.9)
    drawCentredText(TEXTS.blind, 0.47, 0.45)
    local hideEndsAt = state.hideEndsAt
    if hideEndsAt then
        drawCentredText(hud.formatTime(hideEndsAt - now), 0.52, 0.7)
    end
end

function roundHud.rebuild()
    local sides, found, wins = state.sides --[[@as table<integer, string>]], state.found, state.wins
    local total, left = 0, 0
    for serverId, side in pairs(sides) do
        if side == 'props' then
            total += 1
            if not found[serverId] then left += 1 end
        end
    end

    local list = {
        { title = lib.locale('prophunt.hud_round'), value = ('%d/%d'):format(state.round, state.rounds) },
        { title = lib.locale('prophunt.hud_props'), value = ('%d/%d'):format(left, total) },
    }
    for serverId in pairs(sides) do
        list[#list + 1] = { title = util.playerName(serverId), value = lib.locale('prophunt.hud_wins', wins[serverId] or 0) }
    end
    bars = list
end

---@param now integer
function roundHud.draw(now)
    if state.round == 0 then return end

    local hideEndsAt, endsAt = state.hideEndsAt, state.endsAt
    if state.hiding and hideEndsAt then
        ui.timerBar(1, TEXTS.hide, hud.formatTime(hideEndsAt - now))
    elseif endsAt then
        local left = endsAt - now
        ui.timerBar(1, TEXTS.time, hud.formatTime(left))
        ui.timerWarning('prophunt', left)
    end

    for i = 1, #bars do
        ui.timerBar(i + 1, bars[i].title, bars[i].value)
    end
end

function roundHud.reset()
    bars = {}
end

return roundHud
