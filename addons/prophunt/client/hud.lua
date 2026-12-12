local prophunt = require('addons.prophunt.shared.components')

local client = require('addons.prophunt.client.components')
local config = require('addons.prophunt.config.shared')
local RUSH_TIME <const> = config.Prophunt.rushSeconds * 1000
local URGENT <const> = { 240, 98, 68 }
local ACTIVE <const> = { 78, 210, 170 }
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
    rush = lib.locale('prophunt.hud_rush'),
    scan = lib.locale('prophunt.hud_scan'),
    nearby = lib.locale('prophunt.hud_nearby'),
    clear = lib.locale('prophunt.hud_clear'),
    clue = lib.locale('prophunt.hud_clue'),
    auto = lib.locale('prophunt.hud_auto'),
    ready = lib.locale('prophunt.hud_ready'),
    call = lib.locale('prophunt.hud_call'),
    decoy = lib.locale('prophunt.hud_decoy'),
    live = lib.locale('prophunt.hud_live'),
    delay = lib.locale('prophunt.hud_delay'),
}

local roundText, propsText = '', ''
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
    reads = { ecsCore.Player, prophunt.Score },
    resources = { read = { prophunt.Round } },
    run = function(ctx)
        local round = ctx.resource(prophunt.Round) --[[@as ProphuntRound]]
        local props = lib.cache.game?.teams?.props?.players or EMPTY

        local left = 0
        for i = 1, #props do
            local entity = ctx.find(ecsCore.Player, 'serverId', props[i])
            if entity == nil or not ctx.has(entity, prophunt.Found) then left += 1 end
        end

        roundText = ('%d/%d'):format(round.number, round.rounds)
        propsText = ('%d/%d'):format(left, #props)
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
    query = { with = { client.Local } },
    reads = { client.Local, prophunt.Disguise, prophunt.Decoy },
    phase = 'write',
    resources = { read = { prophunt.Round } },
    run = function(ctx)
        local round = ctx.resource(prophunt.Round)
        local seeking = round.phase == prophunt.Phase.seeking
        if not seeking and round.phase ~= prophunt.Phase.hiding then return end
        if not seeking then
            if lib.cache.gameTeam == 'hunters' then return end
            ui.timerBar(1, TEXTS.hide, hud.formatTime(round.hideEndsAt - ctx.now))
        elseif round.endsAt ~= 0 then
            local left = round.endsAt - ctx.now
            local rush = left <= RUSH_TIME
            ui.timerBar(1, rush and TEXTS.rush or TEXTS.time, hud.formatTime(left), rush and URGENT or nil)
            ui.timerWarning('prophunt', left)
        end
        ui.timerBar(2, TEXTS.round, roundText)
        ui.timerBar(3, TEXTS.props, propsText)
        if not seeking or ctx.count == 0 then return end

        local me = ctx.entities[1]
        local locals = ctx.view(client.Local) --[[@as ProphuntLocalStore]]
        local slot = locals.slot[me]
        if lib.cache.gameTeam == 'hunters' then
            if locals.scanUntil[slot] > ctx.now then
                local nearby = locals.nearby[slot]
                ui.timerBar(4, TEXTS.scan, nearby and TEXTS.nearby or TEXTS.clear, nearby and URGENT or ACTIVE)
            else
                local wait = locals.scanReadyAt[slot] - ctx.now
                ui.timerBar(4, TEXTS.scan, wait > 0 and hud.formatTime(wait) or TEXTS.ready)
            end
            if locals.clueUntil[slot] > ctx.now then
                ui.timerBar(5, TEXTS.clue, locals.clue[slot], URGENT)
            end
        elseif ctx.has(me, prophunt.Disguise) then
            local disguises = ctx.view(prophunt.Disguise) --[[@as ProphuntDisguiseStore]]
            local d = disguises.slot[me]
            local nextAt = disguises.nextCallAt[d]
            if nextAt ~= 0 and (round.endsAt == 0 or nextAt < round.endsAt) then
                local left = math.max(0, nextAt - ctx.now)
                ui.timerBar(4, TEXTS.auto, hud.formatTime(left), left <= 5000 and URGENT or nil)
            end
            local wait = disguises.readyAt[d] - ctx.now
            ui.timerBar(5, TEXTS.call, wait > 0 and hud.formatTime(wait) or TEXTS.ready)
            local decoys = ctx.view(prophunt.Decoy) --[[@as ProphuntDecoyStore]]
            local active = decoys.slot[me]
            if active then
                local delay = decoys.callAt[active]
                local untilAt = delay ~= 0 and delay or decoys.expiresAt[active]
                ui.timerBar(6, delay ~= 0 and TEXTS.delay or TEXTS.live, hud.formatTime(math.max(0, untilAt - ctx.now)), ACTIVE)
            else
                ui.timerBar(6, TEXTS.decoy, tostring(disguises.charges[d]))
            end
        end
    end,
}

return { rebuildRoundBars = rebuildRoundBars, drawBlindHint = drawBlindHint, drawRoundHud = drawRoundHud }
