local config = require('addons.prophunt.config.shared')
local prophunt = require('addons.prophunt.shared.components')
local props = require('addons.prophunt.server.props')

local ecsCore = lib.ecs.core

local PROPHUNT <const> = config.Prophunt
local MODELS <const> = PROPHUNT.models
local VARIATIONS <const> = PROPHUNT.variations
local PICK_COOLDOWN <const> = 250
local PLACE_COOLDOWN <const> = 30
local MAX_HEADING <const> = 3600.0
local isHidden = props.isHidden

---@type EcsSystemSpec
local addPlayers = {
    name = 'AddPlayers',
    phase = 'apply',
    receives = { ecsCore.PlayerJoined },
    writes = { prophunt.Score, prophunt.Cooldowns },
    run = function(ctx)
        local joined = ctx.received(ecsCore.PlayerJoined)
        for i = 1, joined.count do
            local entity = joined.entity[i]
            if entity then
                ctx.add(entity, prophunt.Score)
                ctx.add(entity, prophunt.Cooldowns)
            end
        end
    end,
}

---@type EcsSystemSpec
local assignDisguises = {
    name = 'AssignDisguises',
    phase = 'apply',
    after = { 'EndRound' },
    receives = { ecsCore.PlayerSpawned },
    reads = { ecsCore.Player },
    writes = { prophunt.Disguise },
    run = function(ctx)
        local spawned = ctx.received(ecsCore.PlayerSpawned)
        for i = 1, spawned.count do
            local entity = spawned.entity[i]
            if entity and not ctx.has(entity, prophunt.Disguise) and isHidden(ctx, entity) then
                ctx.add(entity, prophunt.Disguise, { model = math.random(#MODELS), variation = 0 })
            end
        end
    end,
}

---@type EcsSystemSpec
local changeDisguises = {
    name = 'ChangeDisguises',
    receives = { prophunt.PropPickRequested },
    reads = { ecsCore.Player },
    writes = { prophunt.Disguise, prophunt.Cooldowns },
    run = function(ctx)
        local picks = ctx.received(prophunt.PropPickRequested)
        if picks.count == 0 then return end

        local cooldowns = ctx.view(prophunt.Cooldowns) --[[@as ProphuntCooldownsStore]]
        for i = 1, picks.count do
            local entity, index, variation = picks.player[i], picks.index[i], picks.variation[i]
            local slot = entity and cooldowns.slot[entity]
            local valid = slot and ctx.has(entity --[[@as EcsEntity]], prophunt.Disguise) and MODELS[index] ~= nil and variation >= 0 and variation < VARIATIONS
            if valid and ctx.now - cooldowns.pickedAt[slot] >= PICK_COOLDOWN and isHidden(ctx, entity --[[@as EcsEntity]]) then
                cooldowns.pickedAt[slot] = ctx.now
                local prop = entity --[[@as EcsEntity]]
                ctx.set(prop, prophunt.Disguise, 'model', index)
                ctx.set(prop, prophunt.Disguise, 'variation', variation)
                ctx.set(prop, prophunt.Disguise, 'placed', false)
                ctx.set(prop, prophunt.Disguise, 'heading', 0.0)
            end
        end
    end,
}

---@type EcsSystemSpec
local placeDisguises = {
    name = 'PlaceDisguises',
    after = { 'ChangeDisguises' },
    receives = { prophunt.PropPlacementRequested },
    reads = { ecsCore.Player },
    writes = { prophunt.Disguise, prophunt.Cooldowns },
    run = function(ctx)
        local requests = ctx.received(prophunt.PropPlacementRequested)
        if requests.count == 0 then return end

        local cooldowns = ctx.view(prophunt.Cooldowns) --[[@as ProphuntCooldownsStore]]
        for i = 1, requests.count do
            local entity, heading = requests.player[i], requests.heading[i]
            local slot = entity and cooldowns.slot[entity]
            local valid = slot and heading == heading and math.abs(heading) <= MAX_HEADING and ctx.has(entity --[[@as EcsEntity]], prophunt.Disguise)
            local placed = requests.placed[i]
            if valid and (ctx.read(entity --[[@as EcsEntity]], prophunt.Disguise, 'placed') ~= placed
                or ctx.now - cooldowns.placedAt[slot] >= PLACE_COOLDOWN) and isHidden(ctx, entity --[[@as EcsEntity]]) then
                cooldowns.placedAt[slot] = ctx.now
                ctx.set(entity --[[@as EcsEntity]], prophunt.Disguise, 'placed', placed)
                ctx.set(entity --[[@as EcsEntity]], prophunt.Disguise, 'heading', heading % 360.0)
            end
        end
    end,
}

return { addPlayers = addPlayers, assignDisguises = assignDisguises, changeDisguises = changeDisguises, placeDisguises = placeDisguises }
