local Config = require('addons.sumo.config.shared')
local sumo = require('addons.sumo.shared.components')
local client = require('addons.sumo.client.components')

local hud = core.hud
local ui = lib.ui
local ecsCore = lib.ecs.core

local COLORS <const> = Config.Sumo.colors
local SHARD_DURATION <const> = 4000
local FLAG_FLY_THROUGH_WINDSCREEN <const> = 32

---@type EcsSystemSpec
local trackMyFighter = {
    name = 'TrackMyFighter',
    phase = 'read',
    query = { with = { sumo.Fighter, ecsCore.Player }, added = { sumo.Fighter, ecsCore.Player } },
    reads = { ecsCore.Player },
    writes = { client.MyFighter },
    run = function(ctx)
        local players = ctx.view(ecsCore.Player)
        for i = 1, ctx.count do
            local fighter = ctx.entities[i]
            if players.serverId[players.slot[fighter]] == lib.cache.serverId then
                ctx.add(fighter, client.MyFighter)
            end
        end
    end,
}

---@type EcsSystemSpec
local markHudDirty = {
    name = 'MarkHudDirty',
    phase = 'read',
    query = { with = { sumo.Fighter }, changed = { sumo.Fighter } },
    resources = { write = { client.LocalView } },
    run = function(ctx)
        if ctx.count > 0 then
            ctx.resource(client.LocalView).hudDirty = true
        end
    end,
}

---@type EcsSystemSpec
local lockSeatbelt = {
    name = 'LockSeatbelt',
    query = { added = { client.MyFighter } },
    receives = { client.PedChanged },
    reads = { ecsCore.Player },
    run = function(ctx)
        local changed = ctx.received(client.PedChanged)
        if ctx.count == 0 then
            if changed.count == 0 then return end

            local me = ctx.find(ecsCore.Player, 'serverId', lib.cache.serverId)
            if not me or not ctx.has(me, client.MyFighter) then return end
        end

        SetPedConfigFlag(lib.cache.ped, FLAG_FLY_THROUGH_WINDSCREEN, false)
    end,
}

---@type EcsSystemSpec
local reactToEliminations = {
    name = 'ReactToEliminations',
    query = { with = { sumo.Fighter }, removed = { sumo.Alive } },
    resources = { read = { sumo.Match }, write = { client.LocalView } },
    run = function(ctx)
        local view = ctx.resource(client.LocalView)
        if ctx.count > 0 then view.hudDirty = true end
        if ctx.count > 0 and view.wasFighting then
            lib.sounds.play('vehicleOut')
            for i = 1, ctx.count do
                if ctx.has(ctx.entities[i], client.MyFighter) then
                    ui.shard(lib.locale('sumo.out_title'), lib.locale('sumo.out'), SHARD_DURATION)
                end
            end
        end
        local phase = ctx.resource(sumo.Match).phase
        view.wasFighting = phase == sumo.Phase.fighting or phase == sumo.Phase.suddenDeath
    end,
}

---@type EcsSystemSpec
local announceRoundStart = {
    name = 'AnnounceRoundStart',
    resources = { read = { sumo.Match }, write = { client.LocalView } },
    run = function(ctx)
        local match, view = ctx.resource(sumo.Match), ctx.resource(client.LocalView)
        if match.round == view.seenRound then return end

        local started = match.phase == sumo.Phase.fighting and match.round > view.seenRound
        view.seenRound = match.round
        if started then
            lib.sounds.play('roundStart')
            ui.midsized(lib.locale('ui.round', match.round), lib.locale('sumo.round_of', match.round, match.rounds), hud.HUD_COLOURS.freemode, SHARD_DURATION)
        end
    end,
}

---@type EcsSystemSpec
local announceSuddenDeath = {
    name = 'AnnounceSuddenDeath',
    resources = { read = { sumo.Match }, write = { client.LocalView } },
    run = function(ctx)
        local view = ctx.resource(client.LocalView)
        local started = ctx.resource(sumo.Match).phase == sumo.Phase.suddenDeath
        if started == view.sawSuddenDeath then return end

        view.sawSuddenDeath = started
        if started then
            lib.sounds.play('flash')
            ui.shard(lib.locale('sumo.sudden_death_title'), lib.locale('sumo.sudden_death'), SHARD_DURATION)
        end
    end,
}

---@type EcsSystemSpec
local showRoundResult = {
    name = 'ShowRoundResult',
    phase = 'apply',
    receives = { client.RoundResultReceived },
    reads = { sumo.Fighter, ecsCore.Player },
    run = function(ctx)
        local results = ctx.received(client.RoundResultReceived)
        for i = 1, results.count do
            lib.sounds.play('roundEnd')
            local winner = results.winner[i]
            local colours = hud.HUD_COLOURS

            if winner == 0 then
                ui.midsized(lib.locale('sumo.round_draw_title'), lib.locale('sumo.round_draw'), colours.grey, SHARD_DURATION)
            else
                local winnerPlayer = GetPlayerFromServerId(winner)
                if winnerPlayer ~= -1 then
                    local fighter = ctx.find(ecsCore.Player, 'serverId', winner)
                    local color = fighter and ctx.read(fighter, sumo.Fighter, 'color')
                    ui.effect('confetti', GetEntityCoords(GetPlayerPed(winnerPlayer)) + vec3(0.0, 0.0, 1.5), color and COLORS[color].rgb)
                end

                if winner == lib.cache.serverId then
                    ui.midsized(lib.locale('sumo.round_won_title'), lib.locale('sumo.round_won'), colours.green, SHARD_DURATION)
                else
                    ui.midsized(lib.locale('sumo.round_lost_title'), lib.locale('sumo.round_lost', lib.playerName(winner)), colours.red, SHARD_DURATION)
                end
            end
        end
    end,
}

return {
    trackMyFighter = trackMyFighter,
    markHudDirty = markHudDirty,
    lockSeatbelt = lockSeatbelt,
    reactToEliminations = reactToEliminations,
    announceRoundStart = announceRoundStart,
    showRoundResult = showRoundResult,
    announceSuddenDeath = announceSuddenDeath,
}
