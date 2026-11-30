local Config = require('addons.tron.config.shared')
local tron = require('addons.tron.shared.components')
local client = require('addons.tron.client.components')

local hud = core.hud
local ui = lib.ui
local ecsCore = lib.ecs.core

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

---@type TronBar[]
local bars = {}
---@type InstructionalButton[]?
local hopButtons
local barSource = 0

---@type EcsSystemSpec
local drawMatchHud = {
    name = 'DrawMatchHud',
    phase = 'write',
    query = { with = { tron.Rider, ecsCore.Player } },
    reads = { tron.Rider, ecsCore.Player },
    resources = { read = { tron.MatchClock }, write = { client.LocalPlayer } },
    run = function(ctx)
        local store = ctx.view(tron.Rider) --[[@as TronRiderStore]]
        local players = ctx.view(ecsCore.Player)
        local localPlayer = ctx.resource(client.LocalPlayer)

        if localPlayer.hudDirty or ctx.count ~= barSource then
            localPlayer.hudDirty = false
            barSource = ctx.count
            local list = {}
            for i = 1, ctx.count do
                local rider = ctx.entities[i]
                local slot = store.slot[rider]
                if store.lives[slot] > 0 then
                    list[#list + 1] = {
                        title = lib.playerName(players.serverId[players.slot[rider]]),
                        value = lib.locale('tron.hud_lives', store.lives[slot]),
                        rgb = COLORS[store.color[slot]].rgb,
                    }
                end
            end
            bars = list
        end

        local clock = ctx.resource(tron.MatchClock)
        if not tron.inPlay(clock.phase) then return end

        if clock.phase == tron.Phase.suddenDeath then
            ui.timerBar(1, TEXTS.suddenDeath, '', SUDDEN_DEATH_RGB)
        elseif clock.endsAt ~= 0 then
            local left = clock.endsAt - ctx.now
            ui.timerBar(1, TEXTS.time, hud.formatTime(left))
            ui.timerWarning('tron', left)
        end

        for i = 1, #bars do
            local bar = bars[i]
            ui.timerBar(i + 1, bar.title, bar.value, bar.rgb)
        end

        local me = ctx.find(ecsCore.Player, 'serverId', lib.cache.serverId)
        local riding = me ~= nil and store.slot[me] ~= nil and store.lives[store.slot[me]] > 0
        if localPlayer.hasHop and riding then
            hopButtons = hopButtons or { { control = INPUT_VEH_HORN, label = lib.locale('tron.button_hop') } }
            ui.instructional(hopButtons)
        end
    end,
}

return { drawMatchHud = drawMatchHud }
