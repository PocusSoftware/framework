local serverConfig = require('addons.prophunt.config.server')
local prophunt = require('addons.prophunt.shared.components')
local props = require('addons.prophunt.server.props')

local games = core.game
local ecsCore = lib.ecs.core

local SETTINGS <const> = serverConfig.Prophunt
local ROUND_END_DELAY <const> = SETTINGS.roundEndDelay * 1000
local HIT_DAMAGE <const> = SETTINGS.hitDamage
local SHOT_RANGE <const> = SETTINGS.shotRange
local SHOT_INTERVAL <const> = SETTINGS.shotInterval

local GetPlayerPed = GetPlayerPed
local GetEntityHealth = GetEntityHealth
local GetEntityCoords = GetEntityCoords
local isHidden = props.isHidden

---@type EcsSystemSpec
local validateShots = {
    name = 'ValidateShots',
    receives = { prophunt.ShotRequested },
    reads = { ecsCore.Player },
    writes = { prophunt.Cooldowns },
    emits = { prophunt.PropShot },
    resources = { read = { prophunt.Round } },
    run = function(ctx)
        local shots = ctx.received(prophunt.ShotRequested)
        if shots.count == 0 then return end

        local round = ctx.resource(prophunt.Round) --[[@as ProphuntRound]]
        if round.phase == prophunt.Phase.waiting or round.phase == prophunt.Phase.hiding or round.allFound then return end

        local cooldowns = ctx.view(prophunt.Cooldowns) --[[@as ProphuntCooldownsStore]]
        for i = 1, shots.count do
            local hunter, targetId = shots.hunter[i], shots.target[i]
            local slot = hunter and cooldowns.slot[hunter]
            local target = slot and ctx.find(ecsCore.Player, 'serverId', targetId)
            local hunterId = target and ctx.read(hunter --[[@as EcsEntity]], ecsCore.Player, 'serverId')
            local ready = hunterId and ctx.now - cooldowns.shotAt[slot] >= SHOT_INTERVAL and games.getTeam(hunterId) == 'hunters'
            if ready and ctx.has(target --[[@as EcsEntity]], prophunt.Disguise) and isHidden(ctx, target --[[@as EcsEntity]]) then
                local hunterPed, propPed = GetPlayerPed(tostring(hunterId)), GetPlayerPed(tostring(targetId))
                if hunterPed ~= 0 and propPed ~= 0 and GetEntityHealth(hunterPed) > 0 and #(GetEntityCoords(hunterPed) - GetEntityCoords(propPed)) <= SHOT_RANGE then
                    cooldowns.shotAt[slot] = ctx.now
                    ctx.emit(prophunt.PropShot, hunter --[[@as EcsEntity]], target --[[@as EcsEntity]])
                end
            end
        end
    end,
}

---@type EcsSystemSpec
local markFoundProps = {
    name = 'MarkFoundProps',
    phase = 'apply',
    receives = { ecsCore.PlayerDied },
    reads = { ecsCore.Player },
    writes = { prophunt.Found, prophunt.Disguise, prophunt.Decoy },
    emits = { prophunt.PropFound },
    resources = { read = { prophunt.Round } },
    run = function(ctx)
        local died = ctx.received(ecsCore.PlayerDied)
        local round = ctx.resource(prophunt.Round)
        if died.count == 0 or round.number == 0 then return end

        for i = 1, died.count do
            local entity = died.entity[i]
            if entity and died.at[i] >= round.startedAt and isHidden(ctx, entity) then
                ctx.add(entity, prophunt.Found)
                if ctx.has(entity, prophunt.Decoy) then ctx.remove(entity, prophunt.Decoy) end
                if ctx.has(entity, prophunt.Disguise) then
                    ctx.remove(entity, prophunt.Disguise)
                end
                ctx.emit(prophunt.PropFound, entity)
            end
        end
    end,
}

---@type EcsSystemSpec
local checkAllFound = {
    name = 'CheckAllFound',
    phase = 'apply',
    after = { 'MarkFoundProps' },
    receives = { prophunt.PropFound, ecsCore.PlayerLeft },
    reads = { ecsCore.Player },
    schedules = { prophunt.RoundEndDue },
    resources = { write = { prophunt.Round }, read = { ecsCore.Game } },
    run = function(ctx)
        local found, left = ctx.received(prophunt.PropFound), ctx.received(ecsCore.PlayerLeft)
        if found.count + left.count == 0 then return end

        local round = ctx.resource(prophunt.Round) --[[@as ProphuntRound]]
        if (round.phase ~= prophunt.Phase.hiding and round.phase ~= prophunt.Phase.seeking) or round.allFound then return end

        local list = games.getTeamPlayers(ctx.resource(ecsCore.Game).id, 'props') or {}
        if #list == 0 then return end

        for i = 1, #list do
            local entity = ctx.find(ecsCore.Player, 'serverId', list[i])
            if entity == nil or not ctx.has(entity, prophunt.Found) then return end
        end

        round.allFound = true
        ctx.emitAfter(ROUND_END_DELAY, prophunt.RoundEndDue, round.number)
    end,
}

---@type EcsSystemSpec
local applyShots = {
    name = 'ApplyShots',
    phase = 'apply',
    receives = { prophunt.PropShot },
    reads = { ecsCore.Player },
    resources = { read = { ecsCore.Game } },
    run = function(ctx)
        local shots = ctx.received(prophunt.PropShot)
        if shots.count == 0 then return end

        local gameId = ctx.resource(ecsCore.Game).id
        for i = 1, shots.count do
            local hunterEntity, propEntity = shots.hunter[i], shots.prop[i]
            local hunter = hunterEntity and ctx.read(hunterEntity, ecsCore.Player, 'serverId')
            local target = propEntity and ctx.read(propEntity, ecsCore.Player, 'serverId')
            if hunter and target then
                games.creditDeath(target, hunter)
                lib.emitClient(target, lib.CLIENT_EVENT.DAMAGE_TAKEN, { damage = HIT_DAMAGE })
                games.emit(gameId, lib.CLIENT_EVENT.PROPHUNT_SHOW_HIT, { target = target, hunter = hunter })
            end
        end
    end,
}

return { validateShots = validateShots, markFoundProps = markFoundProps, checkAllFound = checkAllFound, applyShots = applyShots }
