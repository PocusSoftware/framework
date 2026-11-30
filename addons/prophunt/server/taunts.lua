local config = require('addons.prophunt.config.shared')
local serverConfig = require('addons.prophunt.config.server')
local prophunt = require('addons.prophunt.shared.components')
local props = require('addons.prophunt.server.props')

local games = core.game
local ecsCore = lib.ecs.core

local PROPHUNT <const> = config.Prophunt
local SETTINGS <const> = serverConfig.Prophunt
local TAUNTS <const> = PROPHUNT.taunts
local TAUNT_COUNT <const> = #TAUNTS
local TAUNT_COOLDOWN <const> = SETTINGS.tauntCooldown * 1000
local AUTO_TAUNT_INTERVAL <const> = SETTINGS.autoTauntInterval * 1000
local AUTO_TAUNT_TICK <const> = 1000
local isHidden = props.isHidden

---@type EcsSystemSpec
local acceptTaunts = {
    name = 'AcceptTaunts',
    receives = { prophunt.TauntRequested },
    reads = { ecsCore.Player },
    writes = { prophunt.Cooldowns },
    emits = { prophunt.PropTaunted },
    run = function(ctx)
        local requests = ctx.received(prophunt.TauntRequested)
        if requests.count == 0 then return end

        local cooldowns = ctx.view(prophunt.Cooldowns) --[[@as ProphuntCooldownsStore]]
        for i = 1, requests.count do
            local entity, sound = requests.player[i], requests.sound[i]
            local slot = entity and cooldowns.slot[entity]
            if slot and TAUNTS[sound] ~= nil and isHidden(ctx, entity --[[@as EcsEntity]]) then
                local last = cooldowns.tauntedAt[slot]
                if last == 0 or ctx.now - last >= TAUNT_COOLDOWN then
                    cooldowns.tauntedAt[slot], cooldowns.tauntSound[slot] = ctx.now, sound
                    ctx.emit(prophunt.PropTaunted, entity --[[@as EcsEntity]], sound)
                end
            end
        end
    end,
}

---@type EcsSystemSpec
local tauntAutomatically = {
    name = 'TauntAutomatically',
    interval = AUTO_TAUNT_TICK,
    query = { with = { prophunt.Disguise, prophunt.Cooldowns } },
    writes = { prophunt.Cooldowns },
    emits = { prophunt.PropTaunted },
    resources = { read = { prophunt.Round } },
    run = function(ctx)
        local round = ctx.resource(prophunt.Round) --[[@as ProphuntRound]]
        if round.phase ~= prophunt.Phase.seeking or round.allFound then return end

        local cooldowns = ctx.view(prophunt.Cooldowns) --[[@as ProphuntCooldownsStore]]
        for i = 1, ctx.count do
            local entity = ctx.entities[i]
            if not ctx.has(entity, prophunt.Found) then
                local slot = cooldowns.slot[entity]
                local last = cooldowns.tauntedAt[slot]
                if ctx.now - (last ~= 0 and last or round.hideStartedAt) >= AUTO_TAUNT_INTERVAL then
                    local sound = cooldowns.tauntSound[slot]
                    if sound == 0 then sound = math.random(TAUNT_COUNT) end
                    cooldowns.tauntedAt[slot], cooldowns.tauntSound[slot] = ctx.now, sound
                    ctx.emit(prophunt.PropTaunted, entity, sound)
                end
            end
        end
    end,
}

---@type EcsSystemSpec
local announceTaunts = {
    name = 'AnnounceTaunts',
    phase = 'apply',
    receives = { prophunt.PropTaunted },
    reads = { ecsCore.Player },
    resources = { read = { ecsCore.Game } },
    run = function(ctx)
        local taunted = ctx.received(prophunt.PropTaunted)
        if taunted.count == 0 then return end

        local gameId = ctx.resource(ecsCore.Game).id
        for i = 1, taunted.count do
            local entity = taunted.prop[i]
            local player = entity and ctx.read(entity, ecsCore.Player, 'serverId')
            if player then
                games.emit(gameId, lib.CLIENT_EVENT.PROPHUNT_PLAY_TAUNT, { player = player, sound = taunted.sound[i] })
            end
        end
    end,
}

return { acceptTaunts = acceptTaunts, tauntAutomatically = tauntAutomatically, announceTaunts = announceTaunts }
