local safezone = require('core.server.gamemodes.games.safezone')
local spawns = require('core.server.gamemodes.spawns')
local vehicles = require('core.server.gamemodes.vehicles')
local store = require('core.server.gamemodes.games.state')
local gameEcs = require('core.server.gamemodes.ecs')

local games, toPlayer in store

---@param id integer
---@param data VehicleSpawn
---@param owner integer|string?
---@return integer?
local function spawnVehicle(id, data, owner)
    local game = games[id]
    if game == nil then
        return nil
    end

    owner = owner and toPlayer(owner) or nil

    local vehicle = vehicles.spawn(game, data, owner)
    if vehicle ~= nil then
        game.mode.events.vehicleSpawned(id, vehicle, owner)
        gameEcs.emit(game, lib.ecs.core.VehicleSpawned, vehicle, owner or 0)
    end

    return vehicle
end

---@param id integer
---@return integer[]
local function getVehicles(id)
    return vehicles.getAll(id)
end

---@param id integer
---@param vehicle integer
local function deleteVehicle(id, vehicle)
    vehicles.delete(id, vehicle)
end

---@param game Game
local function spawnModeVehicles(game)
    local list = game.mode.vehicles
    if list == nil then
        return
    end

    for i = 1, #list do
        spawnVehicle(game.id, list[i])
    end
end

---@param game Game
---@param player integer
---@param coords vector4
---@return integer? netId
local function spawnPlayerVehicle(game, player, coords)
    local configured = game.mode.playerVehicle
    ---@type PlayerVehicleConfig?
    local vehicleConfig
    if type(configured) == 'function' then
        vehicleConfig = configured(game.id, player)
    else
        vehicleConfig = configured
    end
    if vehicleConfig == nil then
        return nil
    end

    vehicles.deleteOwned(game.id, player)

    local vehicle = spawnVehicle(game.id, {
        model = vehicleConfig.model,
        type = vehicleConfig.type,
        plate = vehicleConfig.plate,
        coords = coords,
    }, player)

    return vehicle and NetworkGetNetworkIdFromEntity(vehicle) or nil
end

---@param game Game
---@param player integer
---@return string[]?
local function resolveLoadout(game, player)
    local loadout = game.mode.loadout
    if type(loadout) == 'function' then
        return loadout(game.id, player)
    end
    return loadout
end

---@param game Game
---@param player integer
---@param coords? vector4
local function spawnPlayer(game, player, coords)
    if not coords then
        local teamId = game.playerTeam[player]
        local team = teamId and game.teams?[teamId]
        if team then
            coords = spawns.resolve(team.spawnPoints or game.mode.spawnPoints, team.playerIndex[player] or 1)
        else
            coords = spawns.resolve(game.mode.spawnPoints, game.spawnIndex[player])
        end
    end

    if coords == nil then
        return
    end

    if game.spawnedOnStart then
        game.spawnedOnStart[player] = true
    end

    safezone.spawn(game, player, coords)
    local options = game.mode.spawnOptions and game.mode.spawnOptions(game.id, player) or {}
    local vehicle = spawnPlayerVehicle(game, player, coords)
    lib.emitClient(player, lib.CLIENT_EVENT.SPAWN, {
        coords = coords,
        loadout = options.loadout or resolveLoadout(game, player),
        showCountdown = game.mode.countdown,
        noCrits = game.mode.noCrits,
        vehicle = vehicle,
        model = options.model,
        health = options.health,
        armour = options.armour,
        invincible = options.invincible or game.mode.noDamage,
        frozen = options.frozen,
    })
end

---@param id integer
---@param player integer|string
---@param coords? vector4
local function respawn(id, player, coords)
    local game = games[id]
    if game == nil then
        return
    end

    spawnPlayer(game, toPlayer(player), coords)
end

---@param id integer
---@param player integer|string
local function replaceVehicle(id, player)
    local game = games[id]
    if game == nil then
        return
    end

    player = toPlayer(player)
    local old = vehicles.getOwned(id, player)
    if old == nil then
        return
    end

    local coords = GetEntityCoords(old)
    local vehicle = spawnPlayerVehicle(game, player, vec4(coords.x, coords.y, coords.z, GetEntityHeading(old)))
    if vehicle then
        lib.emitClient(player, lib.CLIENT_EVENT.VEHICLE_REPLACED, { vehicle = vehicle })
    end
end

---@param player integer|string
---@param loadout string[]
local function setLoadout(player, loadout)
    lib.emitClient(toPlayer(player), lib.CLIENT_EVENT.LOADOUT_SET, { loadout = loadout })
end

return {
    spawnVehicle = spawnVehicle,
    getVehicles = getVehicles,
    deleteVehicle = deleteVehicle,
    spawnModeVehicles = spawnModeVehicles,
    spawnPlayer = spawnPlayer,
    respawn = respawn,
    replaceVehicle = replaceVehicle,
    setLoadout = setLoadout,
}
