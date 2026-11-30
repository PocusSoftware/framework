local prophunt = require('addons.prophunt.shared.components')

local hud = core.hud
local ui = lib.ui
local ecsCore = lib.ecs.core

local TEXTS <const> = {
    hide = lib.locale('prophunt.hud_hide'),
    time = lib.locale('prophunt.hud_time'),
    blindTitle = lib.locale('prophunt.blind_title'),
    blind = lib.locale('prophunt.blind'),
    round = lib.locale('prophunt.hud_round'),
    props = lib.locale('prophunt.hud_props'),
}

---@class ProphuntBar
---@field title string
---@field value string

---@type ProphuntBar[]
local bars = {}
local builtSignature = -1
local EMPTY <const> = {}
local REBUILD_INTERVAL <const> = 100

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

---@type EcsSystemSpec
local rebuildRoundBars = {
    name = 'RebuildRoundBars',
    interval = REBUILD_INTERVAL,
    query = { with = { prophunt.Score, ecsCore.Player } },
    reads = { prophunt.Score, ecsCore.Player },
    resources = { read = { prophunt.Round } },
    run = function(ctx)
        local round = ctx.resource(prophunt.Round) --[[@as ProphuntRound]]
        local props = lib.cache.game?.teams?.props?.players or EMPTY
        local scores, players = ctx.view(prophunt.Score) --[[@as ProphuntScoreStore]], ctx.view(ecsCore.Player)

        local left = 0
        for i = 1, #props do
            local entity = ctx.find(ecsCore.Player, 'serverId', props[i])
            if entity == nil or not ctx.has(entity, prophunt.Found) then left += 1 end
        end

        local signature = (round.number * 64 + #props) * 64 + left
        for i = 1, ctx.count do
            local entity = ctx.entities[i]
            signature = (signature * 31 + scores.wins[scores.slot[entity]] + 1) * 31 + players.serverId[players.slot[entity]]
        end
        signature = signature * 31 + ctx.count
        if signature == builtSignature then return end
        builtSignature = signature

        local list = {
            { title = TEXTS.round, value = ('%d/%d'):format(round.number, round.rounds) },
            { title = TEXTS.props, value = ('%d/%d'):format(left, #props) },
        }
        for i = 1, ctx.count do
            local entity = ctx.entities[i]
            list[#list + 1] = {
                title = lib.playerName(players.serverId[players.slot[entity]]),
                value = lib.locale('prophunt.hud_wins', scores.wins[scores.slot[entity]]),
            }
        end
        bars = list
    end,
}

---@type EcsSystemSpec
local drawBlindHint = {
    name = 'DrawBlindHint',
    phase = 'write',
    resources = { read = { prophunt.Round } },
    run = function(ctx)
        local round = ctx.resource(prophunt.Round)
        if lib.cache.gameTeam ~= 'hunters' or round.phase ~= prophunt.Phase.hiding then return end

        DrawRect(0.5, 0.5, 1.0, 1.0, 0, 0, 0, 255)
        drawCentredText(TEXTS.blindTitle, 0.4, 0.9)
        drawCentredText(TEXTS.blind, 0.47, 0.45)
        if round.hideEndsAt ~= 0 then
            drawCentredText(hud.formatTime(round.hideEndsAt - ctx.now), 0.52, 0.7)
        end
    end,
}

---@type EcsSystemSpec
local drawRoundHud = {
    name = 'DrawRoundHud',
    phase = 'write',
    resources = { read = { prophunt.Round } },
    run = function(ctx)
        local round = ctx.resource(prophunt.Round)
        if round.number == 0 then return end

        if round.phase == prophunt.Phase.hiding and round.hideEndsAt ~= 0 then
            ui.timerBar(1, TEXTS.hide, hud.formatTime(round.hideEndsAt - ctx.now))
        elseif round.endsAt ~= 0 then
            local left = round.endsAt - ctx.now
            ui.timerBar(1, TEXTS.time, hud.formatTime(left))
            ui.timerWarning('prophunt', left)
        end

        for i = 1, #bars do
            ui.timerBar(i + 1, bars[i].title, bars[i].value)
        end
    end,
}

return { rebuildRoundBars = rebuildRoundBars, drawBlindHint = drawBlindHint, drawRoundHud = drawRoundHud }
