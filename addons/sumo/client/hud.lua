local rules = require('addons.sumo.shared.rules')
local Config = require('addons.sumo.config.shared')
local sumo = require('addons.sumo.shared.components')
local client = require('addons.sumo.client.components')

local hud = core.hud
local ui = lib.ui
local ecsCore = lib.ecs.core

local SUMO <const> = Config.Sumo
local COLORS <const> = SUMO.colors
local MARKER_SPHERE <const> = 28
local SUDDEN_DEATH_RGB <const> = { 255, 60, 60 }
local TEXTS <const> = {
    suddenDeath = lib.locale('sumo.hud_sudden_death'),
    time = lib.locale('sumo.hud_time'),
    round = lib.locale('sumo.hud_round'),
    nextRound = lib.locale('sumo.next_round'),
    out = lib.locale('sumo.hud_out'),
}

local DrawMarker = DrawMarker

---@class SumoBar
---@field title string
---@field value string
---@field rgb integer[]

---@type SumoBar[]
local bars = {}
local barSource = 0
local shownRound, shownRounds = 0, 0
local roundText = ''

---@type EcsSystemSpec
local drawMatchHud = {
    name = 'DrawMatchHud',
    phase = 'write',
    query = { with = { sumo.Fighter, ecsCore.Player } },
    reads = { sumo.Fighter, ecsCore.Player },
    resources = { read = { sumo.Match }, write = { client.LocalView } },
    run = function(ctx)
        local match = ctx.resource(sumo.Match)
        if match.round == 0 then return end

        local view = ctx.resource(client.LocalView)
        if match.round ~= shownRound or match.rounds ~= shownRounds then
            shownRound, shownRounds = match.round, match.rounds
            roundText = ('%d/%d'):format(shownRound, shownRounds)
            view.hudDirty = true
        end

        if view.hudDirty or ctx.count ~= barSource then
            view.hudDirty = false
            barSource = ctx.count

            local store = ctx.view(sumo.Fighter)
            local players = ctx.view(ecsCore.Player)
            ---@type SumoBar[]
            local list = {}
            for i = 1, ctx.count do
                local fighter = ctx.entities[i]
                local slot = store.slot[fighter]
                list[i] = {
                    title = lib.playerName(players.serverId[players.slot[fighter]]),
                    value = ctx.has(fighter, sumo.Alive) and lib.locale('sumo.hud_wins', store.wins[slot]) or TEXTS.out,
                    rgb = COLORS[store.color[slot]].rgb,
                }
            end
            bars = list
        end

        if match.phase == sumo.Phase.fighting and match.checkpoint > 0 then
            local left = match.checkpointAt - ctx.now
            local title = lib.locale('sumo.checkpoint', match.checkpoint, #SUMO.checkpoints)
            local me = ctx.find(ecsCore.Player, 'serverId', lib.cache.serverId)
            if me and ctx.has(me, sumo.Alive) then
                local pos = GetEntityCoords(lib.cache.ped)
                local inside = rules.inside(SUMO.checkpoints[match.checkpoint], pos.x, pos.y)
                title = lib.locale(inside and 'sumo.inside' or 'sumo.outside', match.checkpoint, #SUMO.checkpoints)
            end
            ui.timerBar(1, title, hud.formatTime(left), left <= 5000 and SUDDEN_DEATH_RGB or nil)
            ui.timerWarning('sumo_checkpoint', left)
        elseif match.phase == sumo.Phase.suddenDeath then
            local left = match.endsAt - ctx.now
            ui.timerBar(1, TEXTS.suddenDeath, hud.formatTime(left), SUDDEN_DEATH_RGB)
            ui.timerWarning('sumo_overtime', left)
        elseif match.phase == sumo.Phase.intermission then
            ui.timerBar(1, TEXTS.nextRound, hud.formatTime(match.endsAt - ctx.now))
        elseif match.endsAt ~= 0 then
            local left = match.endsAt - ctx.now
            ui.timerBar(1, TEXTS.time, hud.formatTime(left))
            ui.timerWarning('sumo', left)
        end

        ui.timerBar(2, TEXTS.round, roundText)

        for i = 1, #bars do
            local bar = bars[i]
            ui.timerBar(i + 2, bar.title, bar.value, bar.rgb)
        end
    end,
}

---@type EcsSystemSpec
local drawZone = {
    name = 'DrawZone',
    phase = 'write',
    resources = { read = { sumo.Match } },
    run = function(ctx)
        local match = ctx.resource(sumo.Match)
        if match.phase == sumo.Phase.fighting and match.checkpoint > 0 then
            local zone = SUMO.checkpoints[match.checkpoint]
            local x, y = SUMO.center.x + zone.x, SUMO.center.y + zone.y
            local z = SUMO.center.z - SUMO.arena.floorDepth
            local urgent = match.checkpointAt - ctx.now <= 5000
            local r, g, b = urgent and 255 or 40, urgent and 90 or 210, urgent and 40 or 255
            ---@diagnostic disable-next-line: param-type-mismatch
            DrawMarker(1, x, y, z - 0.1, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, zone.radius * 2, zone.radius * 2, 3.0, r, g, b, 105, false, false, 2, false, nil, nil, false)
            ---@diagnostic disable-next-line: param-type-mismatch
            DrawMarker(0, x, y, z + 4.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.5, 1.5, 1.5, r, g, b, 220, true, false, 2, false, nil, nil, false)
            if match.checkpoint == 1 then ui.helpText(lib.locale('sumo.zone_hint')) end
            return
        end
        local startedAt = match.zoneStartedAt
        if startedAt == 0 then return end

        local diameter = rules.domeRadius(match, ctx.now) * 2
        local center = SUMO.center
        ---@diagnostic disable-next-line: param-type-mismatch
        DrawMarker(MARKER_SPHERE, center.x, center.y, center.z, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.5, 1.5, 1.5, 255, 215, 80, 175, false, false, 2, false, nil, nil, false)
        ---@diagnostic disable-next-line: param-type-mismatch
        DrawMarker(MARKER_SPHERE, center.x, center.y, center.z, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, diameter, diameter, diameter, 255, 40, 40, 60, false, false, 2, false, nil, nil, false)
    end,
}

return { drawMatchHud = drawMatchHud, drawZone = drawZone }
