local config = require('addons.prophunt.config.shared')
local serverConfig = require('addons.prophunt.config.server')
local prophunt = require('addons.prophunt.shared.components')
local props = require('addons.prophunt.server.props')

local games = core.game
local ecsCore = lib.ecs.core
local PROPHUNT <const> = config.Prophunt
local SETTINGS <const> = serverConfig.Prophunt
local TAUNTS <const> = PROPHUNT.taunts
local COOLDOWN <const> = SETTINGS.tauntCooldown * 1000
local INTERVAL <const> = SETTINGS.autoTauntInterval * 1000
local RUSH_INTERVAL <const> = SETTINGS.rushInterval * 1000
local RUSH_TIME <const> = PROPHUNT.rushSeconds * 1000
local AUTO_GAP <const> = 750

---@param round ProphuntRound
---@param now integer
local function seeking(round, now)
    return round.phase == prophunt.Phase.seeking and not round.allFound and (round.endsAt == 0 or now < round.endsAt)
end

---@param round ProphuntRound
---@param now integer
local function nextCall(round, now)
    if round.endsAt == 0 then return now + INTERVAL end
    return math.min(now + INTERVAL, math.max(now, round.endsAt - RUSH_TIME) + RUSH_INTERVAL)
end

---@param ctx EcsContext
---@param entity EcsEntity
local function pedOf(ctx, entity)
    return GetPlayerPed(tostring(ctx.read(entity, ecsCore.Player, 'serverId')))
end

---@param ctx EcsContext
---@param round ProphuntRound
---@param entity EcsEntity
---@param sound integer
local function call(ctx, round, entity, sound)
    local ped = pedOf(ctx, entity)
    if ped == 0 then return false end
    local pos = GetEntityCoords(ped)
    ctx.emit(prophunt.PropTaunted, entity, sound, pos.x, pos.y, pos.z)
    ctx.set(entity, prophunt.Disguise, 'nextCallAt', nextCall(round, ctx.now))
    round.autoReadyAt = ctx.now + AUTO_GAP
    return true
end

---@type EcsSystemSpec
local acceptTaunts = {
    name = 'AcceptTaunts',
    receives = { prophunt.TauntRequested },
    reads = { ecsCore.Player },
    writes = { prophunt.Cooldowns, prophunt.Disguise },
    emits = { prophunt.PropTaunted },
    resources = { write = { prophunt.Round } },
    run = function(ctx)
        local requests = ctx.received(prophunt.TauntRequested)
        if requests.count == 0 then return end
        local round = ctx.resource(prophunt.Round) --[[@as ProphuntRound]]
        if not seeking(round, ctx.now) then return end

        local cooldowns = ctx.view(prophunt.Cooldowns) --[[@as ProphuntCooldownsStore]]
        local disguises = ctx.view(prophunt.Disguise) --[[@as ProphuntDisguiseStore]]
        for i = 1, requests.count do
            local entity, sound = requests.player[i], requests.sound[i]
            local slot = entity and disguises.slot[entity]
            if entity and slot and requests.round[i] == round.number and TAUNTS[sound]
            and ctx.now >= disguises.readyAt[slot] and props.isHidden(ctx, entity)
            and call(ctx, round, entity, sound) then
                cooldowns.tauntSound[cooldowns.slot[entity]] = sound
                ctx.set(entity, prophunt.Disguise, 'readyAt', ctx.now + COOLDOWN)
                if disguises.charges[slot] < PROPHUNT.decoyLimit then
                    ctx.set(entity, prophunt.Disguise, 'charges', disguises.charges[slot] + 1)
                end
            end
        end
    end,
}

---@type EcsSystemSpec
local dropDecoys = {
    name = 'DropDecoys',
    after = { 'AcceptTaunts', 'PlaceDisguises' },
    receives = { prophunt.DecoyRequested },
    reads = { ecsCore.Player },
    writes = { prophunt.Disguise, prophunt.Decoy },
    resources = { read = { prophunt.Round } },
    run = function(ctx)
        local requests = ctx.received(prophunt.DecoyRequested)
        if requests.count == 0 then return end
        local round = ctx.resource(prophunt.Round) --[[@as ProphuntRound]]
        if not seeking(round, ctx.now) then return end

        local disguises = ctx.view(prophunt.Disguise) --[[@as ProphuntDisguiseStore]]
        local dropped = {}
        for i = 1, requests.count do
            local entity, sound = requests.player[i], requests.sound[i]
            local slot = entity and disguises.slot[entity]
            if entity and slot and requests.round[i] == round.number and TAUNTS[sound]
            and disguises.charges[slot] > 0 and not dropped[entity] and not ctx.has(entity, prophunt.Decoy)
            and props.isHidden(ctx, entity) then
                local ped = pedOf(ctx, entity)
                if ped ~= 0 then
                    local pos = GetEntityCoords(ped)
                    local dx, dy = pos.x - PROPHUNT.center.x, pos.y - PROPHUNT.center.y
                    if dx * dx + dy * dy <= PROPHUNT.radius ^ 2 then
                        dropped[entity] = true
                        ctx.set(entity, prophunt.Disguise, 'charges', disguises.charges[slot] - 1)
                        ctx.add(entity, prophunt.Decoy, {
                            round = round.number,
                            model = disguises.model[slot], variation = disguises.variation[slot],
                            heading = disguises.placed[slot] and disguises.heading[slot] or GetEntityHeading(ped),
                            x = pos.x, y = pos.y, z = pos.z, sound = sound,
                            callAt = ctx.now + SETTINGS.decoyDelay * 1000,
                            expiresAt = ctx.now + SETTINGS.decoyLifetime * 1000,
                        })
                    end
                end
            end
        end
    end,
}

---@type EcsSystemSpec
local tauntAutomatically = {
    name = 'TauntAutomatically',
    after = { 'DropDecoys' },
    interval = 250,
    query = { with = { prophunt.Disguise, prophunt.Cooldowns }, without = { prophunt.Found } },
    reads = { ecsCore.Player, prophunt.Cooldowns },
    writes = { prophunt.Disguise, prophunt.Decoy },
    emits = { prophunt.PropTaunted },
    resources = { write = { prophunt.Round } },
    run = function(ctx)
        local round = ctx.resource(prophunt.Round) --[[@as ProphuntRound]]
        if not seeking(round, ctx.now) then return end

        local decoys = ctx.view(prophunt.Decoy) --[[@as ProphuntDecoyStore]]
        for i = 1, decoys.count do
            local entity = decoys.entity[i]
            if ctx.now >= decoys.expiresAt[i] then
                ctx.remove(entity, prophunt.Decoy)
            elseif decoys.callAt[i] ~= 0 and ctx.now >= decoys.callAt[i] and ctx.now >= round.autoReadyAt then
                ctx.emit(prophunt.PropTaunted, entity, decoys.sound[i], decoys.x[i], decoys.y[i], decoys.z[i])
                ctx.set(entity, prophunt.Decoy, 'callAt', 0)
                round.autoReadyAt = ctx.now + AUTO_GAP
            end
        end

        local disguises = ctx.view(prophunt.Disguise) --[[@as ProphuntDisguiseStore]]
        local oldest, due = nil, ctx.now + 1
        for i = 1, ctx.count do
            local entity = ctx.entities[i]
            local at = disguises.nextCallAt[disguises.slot[entity]]
            if at == 0 then
                ctx.set(entity, prophunt.Disguise, 'nextCallAt', nextCall(round, ctx.now))
            elseif at < due and pedOf(ctx, entity) ~= 0 then
                oldest, due = entity, at
            end
        end
        if oldest and ctx.now >= round.autoReadyAt then
            local sound = ctx.read(oldest, prophunt.Cooldowns, 'tauntSound')
            call(ctx, round, oldest, sound ~= 0 and sound or math.random(#TAUNTS))
        end
    end,
}

---@type EcsSystemSpec
local announceTaunts = {
    name = 'AnnounceTaunts',
    phase = 'apply',
    after = { 'CheckAllFound', 'EndRound' },
    receives = { prophunt.PropTaunted },
    resources = { read = { ecsCore.Game, prophunt.Round } },
    run = function(ctx)
        local taunted = ctx.received(prophunt.PropTaunted)
        if taunted.count == 0 then return end
        local round = ctx.resource(prophunt.Round) --[[@as ProphuntRound]]
        if not seeking(round, ctx.now) then return end
        local gameId = ctx.resource(ecsCore.Game).id
        for i = 1, taunted.count do
            local entity = taunted.prop[i]
            if entity and ctx.has(entity, prophunt.Disguise) then
                games.emit(gameId, lib.CLIENT_EVENT.PROPHUNT_PLAY_TAUNT, {
                    round = round.number, sound = taunted.sound[i],
                    x = taunted.x[i], y = taunted.y[i], z = taunted.z[i],
                })
            end
        end
    end,
}

return { acceptTaunts = acceptTaunts, dropDecoys = dropDecoys, tauntAutomatically = tauntAutomatically, announceTaunts = announceTaunts }
