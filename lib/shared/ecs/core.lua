local schema = require('lib.shared.ecs.schema')

local DoesEntityExist = DoesEntityExist
local DeleteEntity = DeleteEntity
local GetEntityCoords = GetEntityCoords
local GetEntityHeading = GetEntityHeading
local GetPlayerPed = GetPlayerPed
local GetVehiclePedIsIn = GetVehiclePedIsIn
local GetPlayerFromServerId = GetPlayerFromServerId
local PlayerPedId = PlayerPedId
local IsDuplicityVersion = IsDuplicityVersion
local ipairs = ipairs
local tostring = tostring

local REMOVE_CHECK_INTERVAL <const> = 500

local core = {
    Player = schema.component('core.Player', { serverId = 'integer' }, { index = { 'serverId' }, replicate = true }),
    ChildOf = schema.ChildOf,
    Claimable = schema.Claimable,
    GameObject = schema.component('core.GameObject', { handle = 'integer' }, {
        onRemove = function(store, slot)
            local handle = store.handle[slot]
            if DoesEntityExist(handle) then
                DeleteEntity(handle)
            end
        end,
    }),
    Position = schema.component('core.Position', { x = { 'number', 0.0 }, y = { 'number', 0.0 }, z = { 'number', 0.0 } }),
    Heading = schema.component('core.Heading', { degrees = { 'number', 0.0 } }),
    HasPed = schema.tag('core.HasPed'),
    Game = schema.resource('core.Game', { id = { 'integer', 0 } }),
    GameStarted = schema.event('core.GameStarted', { { 'at', 'integer' } }),
    PlayerJoined = schema.event('core.PlayerJoined', { { 'player', 'integer' }, { 'entity', 'entity' } }),
    PlayerLeft = schema.event('core.PlayerLeft', { { 'player', 'integer' }, { 'entity', 'entity' } }),
    PlayerSpawned = schema.event('core.PlayerSpawned', { { 'player', 'integer' }, { 'entity', 'entity' }, { 'at', 'integer' } }),
    PlayerDied = schema.event('core.PlayerDied', { { 'player', 'integer' }, { 'entity', 'entity' }, { 'killer', 'integer' }, { 'weapon', 'integer' }, { 'at', 'integer' } }),
    RoundStarted = schema.event('core.RoundStarted', { { 'round', 'integer' }, { 'at', 'integer' } }),
    RoundEnded = schema.event('core.RoundEnded', { { 'round', 'integer' }, { 'at', 'integer' } }),
    MatchEnded = schema.event('core.MatchEnded', { { 'at', 'integer' } }),
    VehicleSpawned = schema.event('core.VehicleSpawned', { { 'handle', 'integer' }, { 'owner', 'integer' } }),
}

local isServer = IsDuplicityVersion ~= nil and IsDuplicityVersion()

---@param serverId integer
---@return integer
local function pedOf(serverId)
    if isServer then
        return GetPlayerPed(tostring(serverId))
    end
    if serverId == lib.cache.serverId then
        return PlayerPedId()
    end
    local player = GetPlayerFromServerId(serverId)
    if player == -1 then return 0 end
    return GetPlayerPed(player)
end

---@param ctx EcsContext
---@param entity EcsEntity
---@param handle integer
---@param positions EcsStore
---@param headings EcsStore
local function writeTransform(ctx, entity, handle, positions, headings)
    local coords = GetEntityCoords(handle)
    local vehicle = GetVehiclePedIsIn(handle, false)
    local heading = GetEntityHeading(vehicle ~= 0 and vehicle or handle)

    local slot = positions.slot[entity]
    if slot then
        positions.x[slot], positions.y[slot], positions.z[slot] = coords.x, coords.y, coords.z
    else
        ctx.add(entity, core.Position, { x = coords.x, y = coords.y, z = coords.z })
    end

    slot = headings.slot[entity]
    if slot then
        headings.degrees[slot] = heading
    else
        ctx.add(entity, core.Heading, { degrees = heading })
    end
end

---@type EcsSystemSpec
local readPlayerPositions = {
    name = 'ReadPlayerPositions',
    phase = 'read',
    query = { with = { core.Player } },
    reads = { core.Player },
    writes = { core.Position, core.Heading, core.HasPed },
    run = function(ctx)
        local players = ctx.view(core.Player)
        local positions, headings = ctx.view(core.Position), ctx.view(core.Heading)
        local list = ctx.entities
        for i = 1, ctx.count do
            local entity = list[i]
            local ped = pedOf(players.serverId[players.slot[entity]])
            local hasPed = ctx.has(entity, core.HasPed)
            if ped == 0 then
                if hasPed then ctx.remove(entity, core.HasPed) end
            else
                if not hasPed then ctx.add(entity, core.HasPed) end
                writeTransform(ctx, entity, ped, positions, headings)
            end
        end
    end,
}

---@type EcsSystemSpec
local readObjectPositions = {
    name = 'ReadObjectPositions',
    phase = 'read',
    query = { with = { core.GameObject } },
    reads = { core.GameObject },
    writes = { core.Position, core.Heading },
    run = function(ctx)
        local objects = ctx.view(core.GameObject)
        local positions, headings = ctx.view(core.Position), ctx.view(core.Heading)
        local list = ctx.entities
        for i = 1, ctx.count do
            local entity = list[i]
            local handle = objects.handle[objects.slot[entity]]
            if DoesEntityExist(handle) then
                writeTransform(ctx, entity, handle, positions, headings)
            end
        end
    end,
}

---@type EcsSystemSpec
local removeMissingObjects = {
    name = 'RemoveMissingObjects',
    phase = 'read',
    interval = REMOVE_CHECK_INTERVAL,
    query = { with = { core.GameObject } },
    reads = { core.GameObject },
    run = function(ctx)
        local objects = ctx.view(core.GameObject)
        local list = ctx.entities
        for i = 1, ctx.count do
            local entity = list[i]
            if not DoesEntityExist(objects.handle[objects.slot[entity]]) then
                ctx.destroy(entity)
            end
        end
    end,
}

---@param spec EcsSystemSpec
---@param defs table<EcsDef, boolean>
---@return boolean
local function touches(spec, defs)
    local query = spec.query or {}
    local lists = { spec.reads or {}, spec.writes or {}, query.with or {}, query.without or {}, query.added or {}, query.removed or {}, query.changed or {} }
    for _, list in ipairs(lists) do
        for _, def in ipairs(list) do
            if defs[def] then return true end
        end
    end
    return false
end

local TRANSFORM <const> = { [core.Position] = true, [core.Heading] = true, [core.HasPed] = true }
local OBJECTS <const> = { [core.GameObject] = true }

---@param specs EcsSystemSpec[]
---@return EcsSystemSpec[]
function core.systemsFor(specs)
    local needsTransform, needsObjects = false, false
    for _, spec in ipairs(specs) do
        needsTransform = needsTransform or touches(spec, TRANSFORM)
        needsObjects = needsObjects or touches(spec, OBJECTS)
    end

    local added = {}
    if needsTransform then
        added[#added + 1] = readPlayerPositions
        added[#added + 1] = readObjectPositions
    end
    if needsObjects then
        added[#added + 1] = removeMissingObjects
    end
    return added
end

return core
