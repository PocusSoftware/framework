local Config = require('addons.prophunt.config.shared')
local state = require('addons.prophunt.client.state')

local MODELS <const> = Config.Prophunt.models
local PED_FEET <const> = 1.0

---@class ProphuntObject
---@field entity integer local object, every client builds its own
---@field model integer
---@field variation integer
---@field ped integer the ped it hangs on, or stands where while placed
---@field placed boolean
---@field heading number

---@type table<integer, ProphuntObject> server id -> the disguise built on this client
local byPlayer = {}
---@type table<integer, integer> object entity -> server id of its prop
local owners = {}

local objects = {
    byPlayer = byPlayer,
    owners = owners,
}

---@param serverId integer
local function removeObject(serverId)
    local object = byPlayer[serverId]
    if object == nil then return end

    byPlayer[serverId] = nil
    owners[object.entity] = nil
    if DoesEntityExist(object.entity) then
        DeleteEntity(object.entity)
    end
end

---@param object ProphuntObject
local function layout(object)
    local entity, ped = object.entity, object.ped
    local min = GetModelDimensions(GetEntityModel(entity))

    if not object.placed then
        FreezeEntityPosition(entity, false)
        AttachEntityToEntity(entity, ped, 0, 0.0, 0.0, -PED_FEET - min.z, 0.0, 0.0, 0.0, false, false, true, false, 2, true)
        return
    end

    DetachEntity(entity, false, false)
    local feet = GetEntityCoords(ped) - vec3(0.0, 0.0, PED_FEET)
    SetEntityCoordsNoOffset(entity, feet.x, feet.y, feet.z - min.z, false, false, false)
    SetEntityHeading(entity, object.heading)
    PlaceObjectOnGroundProperly(entity)
    FreezeEntityPosition(entity, true)
end

---@param serverId integer
---@param disguise ProphuntDisguiseState
local function syncObject(serverId, disguise)
    local player = GetPlayerFromServerId(serverId)
    local ped = player ~= -1 and GetPlayerPed(player) or 0
    if ped == 0 then
        removeObject(serverId)
        return
    end

    local object = byPlayer[serverId] --[[@as ProphuntObject?]]
    if object and (object.model ~= disguise.model or not DoesEntityExist(object.entity)) then
        removeObject(serverId)
        object = nil
    end

    if object == nil then
        local name = MODELS[disguise.model]
        local model = joaat(name) & 0xFFFFFFFF
        if not IsModelInCdimage(model) then
            print(('prophunt: disguise model %s does not exist'):format(name))
            return
        end
        if not HasModelLoaded(model) then
            RequestModel(model)
            return
        end

        local position = GetEntityCoords(ped)
        local entity = CreateObjectNoOffset(model, position.x, position.y, position.z, false, false, false)
        SetModelAsNoLongerNeeded(model)
        object = { entity = entity, model = disguise.model, variation = -1, ped = 0, placed = false, heading = 0.0 }
        byPlayer[serverId] = object
        owners[entity] = serverId
    end

    if object.variation ~= disguise.variation then
        object.variation = disguise.variation
        SetObjectTextureVariation(object.entity, disguise.variation)
    end

    if object.ped ~= ped or object.placed ~= disguise.placed or object.heading ~= disguise.heading then
        object.ped, object.placed, object.heading = ped, disguise.placed, disguise.heading
        SetEntityNoCollisionEntity(object.entity, ped, false)
        layout(object)
    end
end

function objects.syncAll()
    local disguises, found = state.disguises, state.found
    for serverId in pairs(byPlayer) do
        if disguises[serverId] == nil or found[serverId] then
            removeObject(serverId)
        end
    end
    for serverId, disguise in pairs(disguises) do
        if not found[serverId] then
            syncObject(serverId, disguise)
        end
    end
end

function objects.removeAll()
    for serverId in pairs(byPlayer) do
        removeObject(serverId)
    end
end

objects.sync = syncObject

return objects
