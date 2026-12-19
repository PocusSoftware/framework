local Config = require('addons.prophunt.config.shared')
local prophunt = require('addons.prophunt.shared.components')
local client = require('addons.prophunt.client.components')
local util = require('addons.prophunt.client.util')

local ecsCore = lib.ecs.core

local MODELS <const> = Config.Prophunt.models
local PED_FEET <const> = 1.0
local SYNC_INTERVAL <const> = 100
local OUTSIDE_CHECK <const> = 500
local MARKER_ARROW <const> = 2
local OUTSIDE_RGB <const> = { 255, 60, 60 }

local GetEntityCoords = GetEntityCoords
local GetEntityHeading = GetEntityHeading
local SetEntityCoordsNoOffset = SetEntityCoordsNoOffset
local SetEntityHeading = SetEntityHeading
local DoesEntityExist = DoesEntityExist
local GetPlayerFromServerId = GetPlayerFromServerId
local GetPlayerPed = GetPlayerPed
local DrawMarker = DrawMarker
local isOutside = util.isOutside

---@type integer[]
local modelHashes = {}
---@type table<integer, number>
local modelOffsets = {}
for i = 1, #MODELS do
    modelHashes[i] = joaat(MODELS[i]) & 0xFFFFFFFF
end

local objects = {}

---@param hash integer
---@param x number
---@param y number
---@param z number
---@return integer?
local function createProp(hash, x, y, z)
    local handle = CreateObjectNoOffset(hash, x, y, z, false, true, false)
    SetModelAsNoLongerNeeded(hash)
    if handle == 0 or not DoesEntityExist(handle) then return nil end

    SetEntityInvincible(handle, true)
    SetEntityCanBeDamaged(handle, false)
    return handle
end

---@param handle integer
---@return boolean
local function intact(handle)
    return DoesEntityExist(handle) and not HasObjectBeenBroken(handle)
end

---@param handle integer
---@param variation integer
local function applyVariation(handle, variation)
    SetObjectTextureVariation(handle, variation)
end

---@param handle integer
---@param ped integer
---@param offset number
---@param placed boolean
---@param heading number
local function applyLayout(handle, ped, offset, placed, heading)
    SetEntityNoCollisionEntity(handle, ped, false)
    FreezeEntityPosition(handle, true)
    if not placed then return end

    local pos = GetEntityCoords(ped)
    SetEntityCoordsNoOffset(handle, pos.x, pos.y, pos.z + offset, false, false, false)
    SetEntityHeading(handle, heading)
    PlaceObjectOnGroundProperly(handle)
end

---@param store prophunt.DisguiseObject
---@param gameObjects core.GameObject
---@param object EcsEntity
---@param ped integer
---@param variation integer
---@param placed boolean
---@param heading number
local function refresh(store, gameObjects, object, ped, variation, placed, heading)
    local slot = store.slot[object]
    local handle = gameObjects.handle[gameObjects.slot[object]]

    if not intact(handle) then return end

    if store.variation[slot] ~= variation then
        store.variation[slot] = variation
        applyVariation(handle, variation)
    end

    if store.ped[slot] ~= ped or store.placed[slot] ~= placed then
        store.ped[slot], store.placed[slot], store.heading[slot] = ped, placed, heading
        applyLayout(handle, ped, modelOffsets[store.model[slot]], placed, heading)
    elseif placed and store.heading[slot] ~= heading then
        store.heading[slot] = heading
        SetEntityHeading(handle, heading)
    end
end

---@param store EcsSet
---@param parents core.ChildOf
---@param player EcsEntity
---@return EcsEntity?
local function objectOf(store, parents, player)
    for i = 1, store.count do
        local object = store.entity[i]
        if parents.parent[parents.slot[object]] == player then
            return object
        end
    end
    return nil
end

---@param store prophunt.DisguiseObject
---@param gameObjects core.GameObject
---@param serverId integer
---@return integer? handle
function objects.handleOf(store, gameObjects, serverId)
    for i = 1, store.count do
        if store.owner[i] == serverId then
            return gameObjects.handle[gameObjects.slot[store.entity[i]]]
        end
    end
    return nil
end

---@param store prophunt.DisguiseObject
---@param gameObjects core.GameObject
---@param handle integer
---@return integer? serverId
function objects.ownerOf(store, gameObjects, handle)
    for i = 1, store.count do
        if gameObjects.handle[gameObjects.slot[store.entity[i]]] == handle then
            return store.owner[i]
        end
    end
    return nil
end

---@type EcsSystemSpec
objects.syncDisguiseObjects = {
    name = 'SyncDisguiseObjects',
    phase = 'write',
    interval = SYNC_INTERVAL,
    query = { with = { prophunt.Disguise, ecsCore.Player }, without = { prophunt.Found } },
    reads = { prophunt.Disguise, ecsCore.Player, client.Local },
    writes = { client.DisguiseObject, ecsCore.GameObject, ecsCore.ChildOf },
    run = function(ctx)
        local store = ctx.view(client.DisguiseObject)
        local gameObjects, parents = ctx.view(ecsCore.GameObject), ctx.view(ecsCore.ChildOf)
        local disguises = ctx.view(prophunt.Disguise)
        local players, locals = ctx.view(ecsCore.Player), ctx.view(client.Local)
        local ownId = lib.cache.serverId
        local me = ctx.find(ecsCore.Player, 'serverId', ownId)
        local localSlot = me and locals.slot[me]

        for i = 1, store.count do
            local object = store.entity[i]
            local parent = parents.parent[parents.slot[object]]
            if not parent or not ctx.has(parent, prophunt.Disguise) or ctx.has(parent, prophunt.Found) then
                ctx.destroy(object)
            end
        end

        for i = 1, ctx.count do
            local player = ctx.entities[i]
            local serverId = players.serverId[players.slot[player]]
            local d = disguises.slot[player]
            local model, variation = disguises.model[d], disguises.variation[d]

            local playerId = GetPlayerFromServerId(serverId)
            local ped = playerId ~= -1 and GetPlayerPed(playerId) or 0
            local object = objectOf(store, parents, player)

            if object then
                local handle = gameObjects.handle[gameObjects.slot[object]]
                if ped == 0 or not intact(handle) then
                    ctx.destroy(object)
                    object = nil
                end
            end

            if ped ~= 0 then
                local placed, heading = disguises.placed[d], disguises.heading[d]
                if serverId == ownId and localSlot then
                    placed, heading = locals.placed[localSlot], locals.heading[localSlot]
                end

                local slot = object and store.slot[object]
                local matching = slot and store.model[slot] == model
                if object and slot then
                    refresh(store, gameObjects, object, ped, matching and variation or store.variation[slot], placed, heading)
                end
                if not matching then
                    local hash = modelHashes[model]
                    if not IsModelInCdimage(hash) then
                        print(('prophunt: disguise model %s does not exist'):format(MODELS[model]))
                    elseif not HasModelLoaded(hash) then
                        RequestModel(hash)
                    else
                        local position = GetEntityCoords(ped)
                        local handle = createProp(hash, position.x, position.y, position.z)
                        if handle then
                            if object then ctx.destroy(object) end
                            SetEntityVisible(handle, true, false)
                            applyVariation(handle, variation)
                            if not modelOffsets[model] then
                                local min = GetModelDimensions(hash)
                                modelOffsets[model] = -PED_FEET - min.z
                            end
                            applyLayout(handle, ped, modelOffsets[model], placed, heading)
                            ctx.spawn({
                                [client.DisguiseObject] = { owner = serverId, model = model, variation = variation, ped = ped, placed = placed, heading = heading },
                                [ecsCore.GameObject] = { handle = handle },
                                [ecsCore.ChildOf] = { parent = player },
                            })
                        end
                    end
                end
            end
        end
    end,
}

---@type EcsSystemSpec
objects.updateDisguises = {
    name = 'UpdateDisguises',
    phase = 'write',
    after = { 'SyncDisguiseObjects', 'SyncOwnDisguise' },
    query = { with = { client.DisguiseObject, ecsCore.GameObject } },
    reads = { client.DisguiseObject, ecsCore.GameObject, client.Local },
    run = function(ctx)
        local store = ctx.view(client.DisguiseObject)
        local gameObjects = ctx.view(ecsCore.GameObject)
        local ownId = lib.cache.serverId
        local ownProp = false
        for i = 1, ctx.count do
            local object = ctx.entities[i]
            local slot = store.slot[object]
            local ped = store.ped[slot]
            local handle = gameObjects.handle[gameObjects.slot[object]]
            if DoesEntityExist(handle) and DoesEntityExist(ped) then
                if not store.placed[slot] then
                    local pos = GetEntityCoords(ped)
                    SetEntityCoordsNoOffset(handle, pos.x, pos.y, pos.z + modelOffsets[store.model[slot]], false, false, false)
                    SetEntityHeading(handle, GetEntityHeading(ped))
                end
                if store.owner[slot] == ownId then
                    ownProp = ped == lib.cache.ped
                    DisableCamCollisionForEntity(handle)
                    DisableCamCollisionForObject(handle)
                else
                    SetEntityLocallyInvisible(ped)
                end
            end
        end

        local me = ctx.view(client.Local).entity[1]
        local found = me and ctx.has(me, prophunt.Found)
        local hiding = me and lib.cache.gameTeam == 'props' and lib.cache.spawned and (found or (ownProp and ctx.has(me, prophunt.Disguise)))
        client.hidePed(hiding and lib.cache.ped or nil)
        if hiding and found then DisablePlayerFiring(lib.cache.playerId, true) end
    end,
}

---@type EcsSystemSpec
objects.syncDecoys = {
    name = 'SyncDecoys',
    phase = 'write',
    interval = SYNC_INTERVAL,
    resources = { read = { prophunt.Round } },
    query = { with = { prophunt.Decoy, prophunt.Disguise, ecsCore.Player }, without = { prophunt.Found } },
    reads = { prophunt.Decoy, prophunt.Disguise, ecsCore.Player },
    writes = { client.DecoyObject, ecsCore.GameObject, ecsCore.ChildOf },
    run = function(ctx)
        local store = ctx.view(client.DecoyObject)
        if ctx.count == 0 and store.count == 0 then return end

        local round = ctx.resource(prophunt.Round)
        local seeking = round.phase == prophunt.Phase.seeking
        local decoys = ctx.view(prophunt.Decoy)
        local parents = ctx.view(ecsCore.ChildOf)
        local gameObjects = ctx.view(ecsCore.GameObject)
        for i = 1, store.count do
            local object = store.entity[i]
            local parent = parents.parent[parents.slot[object]]
            local slot = parent and decoys.slot[parent]
            if not seeking or not parent or not slot or decoys.round[slot] ~= round.number or not ctx.has(parent, prophunt.Disguise) or ctx.has(parent, prophunt.Found)
            or ctx.now >= store.expiresAt[i] or ctx.now >= decoys.expiresAt[slot] or not intact(gameObjects.handle[gameObjects.slot[object]]) then
                ctx.destroy(object)
            else
                store.expiresAt[i] = decoys.expiresAt[slot]
            end
        end

        if not seeking then return end
        for i = 1, ctx.count do
            local player = ctx.entities[i]
            local slot = decoys.slot[player]
            if decoys.round[slot] == round.number and ctx.now < decoys.expiresAt[slot] and not objectOf(store, parents, player) then
                local hash = modelHashes[decoys.model[slot]]
                if IsModelInCdimage(hash) then
                    if not HasModelLoaded(hash) then
                        RequestModel(hash)
                    else
                        local min = GetModelDimensions(hash)
                        local handle = createProp(hash, decoys.x[slot], decoys.y[slot], decoys.z[slot] - PED_FEET - min.z)
                        if handle then
                            applyVariation(handle, decoys.variation[slot])
                            SetEntityHeading(handle, decoys.heading[slot])
                            PlaceObjectOnGroundProperly(handle)
                            FreezeEntityPosition(handle, true)
                            SetEntityCollision(handle, false, false)
                            ctx.spawn({
                                [client.DecoyObject] = { expiresAt = decoys.expiresAt[slot] },
                                [ecsCore.GameObject] = { handle = handle },
                                [ecsCore.ChildOf] = { parent = player },
                            })
                        end
                    end
                end
            end
        end
    end,
}

---@type EcsSystemSpec
objects.syncOwnDisguise = {
    name = 'SyncOwnDisguise',
    phase = 'write',
    query = { with = { client.Local } },
    writes = { client.Local, client.DisguiseObject },
    reads = { ecsCore.GameObject },
    run = function(ctx)
        if ctx.count == 0 then return end

        local locals = ctx.view(client.Local)
        local slot = locals.slot[ctx.entities[1]]
        if not locals.syncOwn[slot] then return end
        locals.syncOwn[slot] = false

        local store = ctx.view(client.DisguiseObject)
        local gameObjects = ctx.view(ecsCore.GameObject)
        local ownId = lib.cache.serverId
        for i = 1, store.count do
            if store.owner[i] == ownId then
                refresh(store, gameObjects, store.entity[i], store.ped[i], store.variation[i], locals.placed[slot], locals.heading[slot])
            end
        end
    end,
}

---@type EcsSystemSpec
objects.flagOutsideObjects = {
    name = 'FlagOutsideObjects',
    interval = OUTSIDE_CHECK,
    query = { with = { client.DisguiseObject } },
    reads = { ecsCore.GameObject },
    writes = { client.Outside },
    run = function(ctx)
        local gameObjects = ctx.view(ecsCore.GameObject)
        for i = 1, ctx.count do
            local object = ctx.entities[i]
            local handle = gameObjects.handle[gameObjects.slot[object]]
            local outside = DoesEntityExist(handle) and isOutside(GetEntityCoords(handle))
            local flagged = ctx.has(object, client.Outside)
            if outside and not flagged then
                ctx.add(object, client.Outside)
            elseif not outside and flagged then
                ctx.remove(object, client.Outside)
            end
        end
    end,
}

---@type EcsSystemSpec
objects.drawOutsideMarkers = {
    name = 'DrawOutsideMarkers',
    phase = 'write',
    query = { with = { client.DisguiseObject, client.Outside } },
    reads = { ecsCore.GameObject },
    resources = { read = { prophunt.Round } },
    run = function(ctx)
        if ctx.count == 0 or lib.cache.gameTeam ~= 'hunters' or ctx.resource(prophunt.Round).phase == prophunt.Phase.hiding then return end

        local gameObjects = ctx.view(ecsCore.GameObject)
        for i = 1, ctx.count do
            local handle = gameObjects.handle[gameObjects.slot[ctx.entities[i]]]
            if DoesEntityExist(handle) then
                local position = GetEntityCoords(handle)
                ---@diagnostic disable-next-line: param-type-mismatch
                DrawMarker(MARKER_ARROW, position.x, position.y, position.z + 2.0, 0.0, 0.0, 0.0, 180.0, 0.0, 0.0, 1.0, 1.0, 1.0, OUTSIDE_RGB[1], OUTSIDE_RGB[2], OUTSIDE_RGB[3], 200, true, true, 2, false, nil, nil, false)
            end
        end
    end,
}

return objects
