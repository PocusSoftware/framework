local Config = require('addons.prophunt.config.shared')
local prophunt = require('addons.prophunt.shared.components')
local client = require('addons.prophunt.client.components')
local objects = require('addons.prophunt.client.objects')
local util = require('addons.prophunt.client.util')

local ecsCore = lib.ecs.core

local PROPHUNT <const> = Config.Prophunt
local SHOT_DISTANCE <const> = 150.0
local SHAPE_TEST_SHOT <const> = 1 | 2 | 8 | 16

---@param ctx EcsContext
---@param entity integer
---@return integer? serverId
local function propHit(ctx, entity)
    if entity == 0 then return nil end

    local owner = objects.ownerOf(ctx.view(client.DisguiseObject) --[[@as ProphuntDisguiseObjectStore]], ctx.view(ecsCore.GameObject), entity)
    if owner then return owner end

    local disguises, players = ctx.view(prophunt.Disguise), ctx.view(ecsCore.Player)
    for i = 1, disguises.count do
        local prop = disguises.entity[i]
        if not ctx.has(prop, prophunt.Found) then
            local serverId = players.serverId[players.slot[prop]]
            local player = GetPlayerFromServerId(serverId)
            if player ~= -1 and GetPlayerPed(player) == entity then
                return serverId
            end
        end
    end
    return nil
end

---@type EcsSystemSpec
local controlHunter = {
    name = 'ControlHunter',
    query = { with = { client.Local } },
    reads = { prophunt.Disguise, ecsCore.Player, client.DisguiseObject, ecsCore.GameObject },
    writes = { client.Local },
    resources = { read = { prophunt.Round } },
    run = function(ctx)
        if ctx.count == 0 or lib.cache.gameTeam ~= 'hunters' then return end

        local locals = ctx.view(client.Local) --[[@as ProphuntLocalStore]]
        local slot = locals.slot[ctx.entities[1]]
        local round = ctx.resource(prophunt.Round)

        local hiding = round.phase == prophunt.Phase.hiding
        if hiding and lib.cache.spawned then
            FreezeEntityPosition(lib.cache.ped, true)
            locals.frozen[slot] = true
        elseif locals.frozen[slot] then
            FreezeEntityPosition(lib.cache.ped, false)
            locals.frozen[slot] = false
        end

        if hiding then
            DisablePlayerFiring(lib.cache.playerId, true)
            return
        end

        if round.number > 0 and IsPedShooting(lib.cache.ped) then
            local _, _, entity = util.castCameraRay(SHOT_DISTANCE, SHAPE_TEST_SHOT)
            local target = propHit(ctx, entity)
            if target then
                lib.emitServer(lib.SERVER_EVENT.PROPHUNT_SHOT, { target = target })
            else
                ApplyDamageToPed(lib.cache.ped, PROPHUNT.missDamage, false)
            end
        end
    end,
}

return { controlHunter = controlHunter }
