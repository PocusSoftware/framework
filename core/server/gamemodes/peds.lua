local games = require('core.server.gamemodes.games.state').games

---@class PedSpawn
---@field model string | integer Model name or hash.
---@field coords vector4 Position and heading.
---@field pedType integer? Defaults to 4.
---@field onOwnerChanged fun(ped: integer, owner: integer, previous: integer?)?
---@field onOwnerTimeout fun(ped: integer)?
---@field ownerTimeout integer? Milliseconds without a game member, default 15000.
---@field onLost fun(ped: integer)?

---@class GamePed
---@field bucket integer
---@field model integer
---@field netId integer
---@field watching boolean?
---@field task fun(ped: integer)?
---@field taskOwner integer?

---@type table<integer, table<integer, GamePed>>
local registries = {}

---@param registry table<integer, GamePed>
---@param ped integer
local function valid(registry, ped)
    local entry = registry[ped]
    if not entry then return false end
    if DoesEntityExist(ped) and GetEntityRoutingBucket(ped) == entry.bucket
    and NetworkGetNetworkIdFromEntity(ped) == entry.netId
    and (GetEntityModel(ped) & 0xFFFFFFFF) == entry.model then
        return true
    end
    if not entry.watching then registry[ped] = nil end
    return false
end

---@param id integer
---@param ped integer
---@return integer? owner Server ID, 0 while no game member owns it, nil if untracked or gone.
local function getOwner(id, ped)
    local registry, game = registries[id], games[id]
    if not registry or not game or not valid(registry, ped) then return nil end
    local owner = NetworkGetEntityOwner(ped)
    return game.playerIndex[owner] and owner or 0
end

local function notify(callback, ...)
    if not callback then return end
    local ok, err = xpcall(callback, debug.traceback, ...)
    if not ok then Citizen.Trace(('[peds] %s\n'):format(err)) end
end

---@param entry GamePed
---@param ped integer
---@param owner integer
local function applyTask(entry, ped, owner)
    if not entry.task or entry.taskOwner == owner then return end
    entry.taskOwner = owner
    if owner > 0 then notify(entry.task, ped) end
end

---@param data PedSpawn?
---@param game Game
---@param id integer
---@param registry table<integer, GamePed>
---@param ped integer
local function watch(game, id, registry, ped, data)
    local entry = registry[ped]
    entry.watching = true
    data = data or {}
    local changed, timeout, lost = data.onOwnerChanged, data.onOwnerTimeout, data.onLost
    local grace = data.ownerTimeout or 15000
    ---@type integer?, integer?
    local previous, deadline
    lib.tick.add(function(now)
        if games[id] ~= game or game.state == 'ended' or registry[ped] ~= entry then return false end
        if not entry.task and not changed and not timeout and not lost then
            entry.watching = nil
            return false
        end
        local owner = getOwner(id, ped)
        if owner == nil then
            registry[ped] = nil
            notify(lost, ped)
            return false
        end
        if owner ~= previous then
            local old = previous
            previous = owner
            deadline = owner == 0 and now + grace or nil
            notify(changed, ped, owner, old)
        elseif deadline and now >= deadline then
            deadline = nil
            notify(timeout, ped)
        end
        if registry[ped] == entry and game.state ~= 'ended' then
            applyTask(entry, ped, owner)
        end
    end, 250, nil, 250)
end

---@param id integer
---@param ped integer
---@param task fun(ped: integer)
---@return boolean
local function setTask(id, ped, task)
    local game = games[id]
    if not game or game.state == 'ended' then return false end
    if type(task) ~= 'function' then
        local mt = getmetatable(task)
        if type(mt) ~= 'table' or not mt.__call then return false end
    end
    local owner = getOwner(id, ped)
    if owner == nil then return false end
    local registry = registries[id]
    local entry = registry[ped]
    entry.task, entry.taskOwner = task, nil
    if not entry.watching then watch(game, id, registry, ped) end
    applyTask(entry, ped, owner)
    return true
end

---@param id integer
---@param ped integer
---@return boolean
local function clearTask(id, ped)
    local owner = getOwner(id, ped)
    if owner == nil then return false end
    local entry = registries[id][ped]
    if not entry.task then return false end
    entry.task, entry.taskOwner = nil, nil
    if owner > 0 then ClearPedTasks(ped) end
    return true
end

---@param id integer
---@param data PedSpawn
---@return integer? ped
local function spawn(id, data)
    local game = games[id]
    if not game or game.state == 'ended' then return end

    ---@type integer
    local model = (type(data.model) == 'string' and joaat(data.model) or data.model) & 0xFFFFFFFF
    local pos = data.coords
    local ped = CreatePed(data.pedType or 4, model, pos.x, pos.y, pos.z, pos.w, true, true)
    if ped == 0 or not DoesEntityExist(ped) then return end

    SetEntityOrphanMode(ped, 2)
    SetEntityRoutingBucket(ped, game.bucket)
    local registry = registries[id] or {}
    registries[id] = registry
    registry[ped] = { bucket = game.bucket, model = model, netId = NetworkGetNetworkIdFromEntity(ped) }
    if data.onOwnerChanged or data.onOwnerTimeout or data.onLost then
        watch(game, id, registry, ped, data)
    end
    return ped
end

---@param id integer
---@return integer[]
local function getAll(id)
    ---@type integer[]
    local list = {}
    local registry = registries[id]
    if registry then
        for ped in pairs(registry) do
            if valid(registry, ped) then list[#list + 1] = ped end
        end
    end
    return list
end

---@param id integer
---@param ped integer
local function delete(id, ped)
    local registry = registries[id]
    if not registry then return end
    local exists = valid(registry, ped)
    registry[ped] = nil
    if exists then DeleteEntity(ped) end
end

local function deleteAll(id)
    local registry = registries[id]
    if not registry then return end
    for ped in pairs(registry) do delete(id, ped) end
    registries[id] = nil
end

AddEventHandler('onResourceStop', function(resource)
    if resource ~= lib.resourceName then return end
    for id in pairs(registries) do deleteAll(id) end
end)

return {
    spawn = spawn,
    setTask = setTask,
    clearTask = clearTask,
    getOwner = getOwner,
    getAll = getAll,
    delete = delete,
    deleteAll = deleteAll,
}
