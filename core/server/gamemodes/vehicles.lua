---@alias VehicleType 'automobile' | 'bike' | 'boat' | 'heli' | 'plane' | 'submarine' | 'trailer' | 'train'

---@class VehicleSpawn
---@field model string | integer Model name or hash.
---@field type VehicleType? Must match the `type` in vehicles.meta, defaults to `automobile`.
---@field coords vector4
---@field plate string?
---@field locked boolean? Locks the doors so players can not enter.

---@type table<integer, table<integer, integer | false>> gameId -> vehicle -> owner (false when unowned)
local gameVehicles = {}

---@param game { id: integer, bucket: integer }
---@param data VehicleSpawn
---@param owner integer?
---@return integer? vehicle
local function spawn(game, data, owner)
    local model <const> = data.model
    local hash <const> = type(model) == 'string' and joaat(model) & 0xFFFFFFFF or model

    local coords <const> = data.coords
    local vehicle = CreateVehicleServerSetter(hash, data.type or 'automobile', coords.x, coords.y, coords.z, coords.w)
    if vehicle == 0 or not DoesEntityExist(vehicle) then
        print(('failed to create vehicle %s for game %s'):format(model, game.id))
        return nil
    end

    SetEntityOrphanMode(vehicle, 2)
    SetEntityRoutingBucket(vehicle, game.bucket)

    if data.plate then
        SetVehicleNumberPlateText(vehicle, data.plate)
    end

    if data.locked then
        SetVehicleDoorsLocked(vehicle, 2)
    end

    local registry = gameVehicles[game.id]
    if registry == nil then
        registry = {}
        gameVehicles[game.id] = registry
    end
    registry[vehicle] = owner or false

    return vehicle
end

---@param gameId integer
---@param vehicle integer
local function delete(gameId, vehicle)
    local registry = gameVehicles[gameId]
    if registry == nil or registry[vehicle] == nil then
        return
    end

    registry[vehicle] = nil

    if DoesEntityExist(vehicle) then
        DeleteEntity(vehicle)
    end
end

---@param gameId integer
local function deleteAll(gameId)
    local registry = gameVehicles[gameId]
    if registry == nil then
        return
    end

    gameVehicles[gameId] = nil

    for vehicle in pairs(registry) do
        if DoesEntityExist(vehicle) then
            DeleteEntity(vehicle)
        end
    end
end

---@param gameId integer
---@param owner integer
local function deleteOwned(gameId, owner)
    local registry = gameVehicles[gameId]
    if registry == nil then
        return
    end

    for vehicle, vehicleOwner in pairs(registry) do
        if vehicleOwner == owner then
            delete(gameId, vehicle)
        end
    end
end

---@param gameId integer
---@param owner integer
---@return integer?
local function getOwned(gameId, owner)
    local registry = gameVehicles[gameId]
    if registry == nil then
        return nil
    end

    for vehicle, vehicleOwner in pairs(registry) do
        if vehicleOwner == owner and DoesEntityExist(vehicle) then
            return vehicle
        end
    end

    return nil
end

---@param gameId integer
---@return integer[]
local function getAll(gameId)
    ---@type integer[]
    local list = {}

    local registry = gameVehicles[gameId]
    if registry == nil then
        return list
    end

    for vehicle in pairs(registry) do
        if DoesEntityExist(vehicle) then
            list[#list + 1] = vehicle
        else
            registry[vehicle] = nil
        end
    end

    return list
end

AddEventHandler('onResourceStop', function(resource)
    if resource ~= lib.resourceName then
        return
    end

    for gameId in pairs(gameVehicles) do
        deleteAll(gameId)
    end
end)

return {
    spawn = spawn,
    delete = delete,
    deleteAll = deleteAll,
    deleteOwned = deleteOwned,
    getOwned = getOwned,
    getAll = getAll,
}
