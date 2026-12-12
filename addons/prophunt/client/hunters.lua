local Config = require('addons.prophunt.config.shared')
local prophunt = require('addons.prophunt.shared.components')
local client = require('addons.prophunt.client.components')
local objects = require('addons.prophunt.client.objects')
local util = require('addons.prophunt.client.util')

local ecsCore = lib.ecs.core

local PROPHUNT <const> = Config.Prophunt
local INPUT_CONTEXT <const> = 38
local SCAN_BUTTONS <const> = { { control = INPUT_CONTEXT, label = lib.locale('prophunt.button_scan', PROPHUNT.scanRadius) } }
local SCAN_DURATION <const> = 2500
local SCAN_COOLDOWN <const> = PROPHUNT.scanCooldown * 1000

---@param objects EcsStore
---@param handles EcsStore
---@param position vector3
local function nearby(objects, handles, position)
    for i = 1, objects.count do
        local handle = handles.handle[handles.slot[objects.entity[i]]]
        if DoesEntityExist(handle) and #(GetEntityCoords(handle) - position) <= PROPHUNT.scanRadius then
            return true
        end
    end
    return false
end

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
    reads = { prophunt.Disguise, ecsCore.Player, client.DisguiseObject, client.DecoyObject, ecsCore.GameObject },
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

        if round.phase ~= prophunt.Phase.seeking or not lib.cache.spawned then return end
        if ctx.now >= locals.scanReadyAt[slot] and not lib.isInputBlocked() then
            lib.ui.instructional(SCAN_BUTTONS)
            if IsControlJustPressed(0, INPUT_CONTEXT) then
                local handles, position = ctx.view(ecsCore.GameObject), GetEntityCoords(lib.cache.ped)
                locals.nearby[slot] = nearby(ctx.view(client.DisguiseObject), handles, position)
                  or nearby(ctx.view(client.DecoyObject), handles, position)
                locals.scanUntil[slot] = ctx.now + SCAN_DURATION
                locals.scanReadyAt[slot] = ctx.now + SCAN_COOLDOWN
                lib.sounds.play(locals.nearby[slot] and 'pickup' or 'back')
            end
        end

        if IsPedShooting(lib.cache.ped) then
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
