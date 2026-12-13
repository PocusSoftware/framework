local prophunt = require('addons.prophunt.shared.components')
local client = require('addons.prophunt.client.components')

local audio = require('addons.prophunt.client.audio')
local hud = core.hud
local ui = lib.ui
local ecsCore = lib.ecs.core

local SHARD_DURATION <const> = 4000

---@type EcsSystemSpec
local trackLocalPlayer = {
    name = 'TrackLocalPlayer',
    phase = 'read',
    query = { with = { ecsCore.Player }, added = { ecsCore.Player } },
    reads = { ecsCore.Player },
    writes = { client.Local },
    run = function(ctx)
        local players = ctx.view(ecsCore.Player)
        for i = 1, ctx.count do
            local entity = ctx.entities[i]
            if players.serverId[players.slot[entity]] == lib.cache.serverId then
                ctx.add(entity, client.Local)
                audio.open()
            end
        end
    end,
}

---@type EcsSystemSpec
local announceRoundChanges = {
    name = 'AnnounceRoundChanges',
    query = { with = { client.Local } },
    reads = { ecsCore.Player },
    writes = { client.Local },
    resources = { read = { prophunt.Round } },
    run = function(ctx)
        if ctx.count == 0 then return end

        local me = ctx.entities[1]
        local locals = ctx.view(client.Local) --[[@as ProphuntLocalStore]]
        local slot = locals.slot[me]
        local round = ctx.resource(prophunt.Round) --[[@as ProphuntRound]]

        local hiding = round.phase == prophunt.Phase.hiding
        local roundStarted = round.number > locals.seenRound[slot]
        local released = locals.seenHiding[slot] and round.phase == prophunt.Phase.seeking and not roundStarted
        local found = ctx.has(me, prophunt.Found)
        local justFound = found and not locals.seenFound[slot]
        locals.seenRound[slot], locals.seenHiding[slot], locals.seenFound[slot] = round.number, hiding, found

        local colours = hud.HUD_COLOURS
        local hunting = lib.cache.gameTeam == 'hunters'
        if roundStarted or round.phase == prophunt.Phase.intermission or justFound then
            audio.stopPreview()
        end
        if roundStarted then
            lib.sounds.play('roundStart')
            locals.hasPlacedHeading[slot] = false
            locals.scanReadyAt[slot], locals.scanUntil[slot], locals.clueUntil[slot] = 0, 0, 0
            locals.lookedIndex[slot], locals.nextLookCheckAt[slot] = 0, 0
            ui.midsized(lib.locale('ui.round', round.number), lib.locale(hunting and 'prophunt.round_hunt' or 'prophunt.round_hide'), hunting and colours.red or colours.blue, SHARD_DURATION)
        elseif released then
            lib.sounds.play('go')
            ui.midsized(lib.locale('prophunt.released_title'), lib.locale(hunting and 'prophunt.released_hunt' or 'prophunt.released_hide'), colours.red, SHARD_DURATION)
        elseif justFound then
            local othersHidden = false
            local props = lib.cache.game?.teams?.props?.players
            for i = 1, props and #props or 0 do
                local entity = ctx.find(ecsCore.Player, 'serverId', props[i])
                if entity == nil or not ctx.has(entity, prophunt.Found) then othersHidden = true end
            end
            ui.shard(lib.locale('prophunt.found_title'), lib.locale(othersHidden and 'prophunt.found' or 'prophunt.found_last'), SHARD_DURATION)
        end
    end,
}

return { trackLocalPlayer = trackLocalPlayer, announceRoundChanges = announceRoundChanges }
