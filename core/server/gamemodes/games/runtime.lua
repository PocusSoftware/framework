local dbModeData = require('core.server.database.modedata')
local identity = require('core.server.identity')
local store = require('core.server.gamemodes.games.state')

local games, toPlayer, syncState in store

---@param id integer
---@param key string
---@param value any
local function setState(id, key, value)
    local game = games[id]
    if game == nil then
        return
    end

    game.data[key] = value
    syncState(game)
end

---@alias ZoneShape 'sphere' | 'cylinder' | 'rectangle'

---@class GameZoneOptions
---@field onEnter fun(player: integer?, entity: integer)? `player` is the entity's owner, nil for an unowned entity
---@field onExit fun(player: integer?, entity: integer)?

---@param id integer
---@param shape ZoneShape
---@param data ColshapeSphereProperties | ColshapeCylinderProperties | ColshapeRectangleProperties
---@param options GameZoneOptions
---@return CColshape?
local function addZone(id, shape, data, options)
    local game = games[id]
    if game == nil then
        return nil
    end

    data = table.clone(data)

    local function wrap(handler)
        if handler == nil then return nil end
        return function(entity)
            local owner = NetworkGetEntityOwner(entity)
            handler(owner > 0 and owner or nil, entity)
        end
    end

    data.bucket = game.bucket
    data.onEnter = wrap(options.onEnter)
    data.onExit = wrap(options.onExit)

    local newShape = shape == 'cylinder' and lib.colshapes.newCylinder or shape == 'rectangle' and lib.colshapes.newRectangle or lib.colshapes.newSphere
    local zone = newShape(data --[[@as any]])
    game.zones[#game.zones + 1] = zone
    return zone
end

---@param id integer
---@param interval integer ms
---@param handler fun()
local function addTick(id, interval, handler)
    local game = games[id]
    if game == nil then
        return
    end

    CreateThread(function()
        while games[id] == game do
            handler()
            Wait(interval)
        end
    end)
end

---@param id integer
---@param player unknown
---@return table?
local function getData(id, player)
    local game = games[id]
    local license = identity.getLicense(tostring(toPlayer(player)))
    if game == nil or license == nil then
        return nil
    end
    return dbModeData.get(game.mode.store, license)
end

---@param id integer
---@param player unknown
local function saveData(id, player)
    local game = games[id]
    local license = identity.getLicense(tostring(toPlayer(player)))
    if game ~= nil and license ~= nil then
        dbModeData.save(game.mode.store, license)
    end
end

return {
    setState = setState,
    addZone = addZone,
    addTick = addTick,
    getData = getData,
    saveData = saveData,
}
