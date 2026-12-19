local store = require('core.server.gamemodes.games.state')

local games, playerToGame, toPlayer in store

local ecs = lib.ecs
local core = ecs.core

---@class GameEcs
---@field world EcsPublicWorld
---@field handle EcsCoreHandle

local gameEcs = {}

---@param game Game
local function startTicking(game)
    local attached = game.ecs --[[@as GameEcs]]
    local world = attached.world
    lib.tick.add(function(now)
        if games[game.id] ~= game or game.ecs ~= attached then return false end
        world:step(now)
    end, world.tickInterval)
end

---@param game Game
function gameEcs.create(game)
    if ecs.getMode(game.mode.id) == nil then return end

    local mode = game.mode.id
    local world, handle = ecs.createWorld(mode, {
        replicate = function(batch)
            local payload = { mode = mode, batch = batch }
            local players = game.players
            for i = 1, #players do
                lib.emitClient(players[i], lib.CLIENT_EVENT.ECS_SYNC, payload)
            end
        end,
    })
    handle.setResource(core.Game, 'id', game.id)
    game.ecs = { world = world, handle = handle }
    startTicking(game)
end

---@param game Game
---@param player integer
function gameEcs.addPlayer(game, player)
    local attached = game.ecs
    if attached == nil then return end

    attached.handle.addPlayer(player)
    local snapshot = attached.handle.snapshot()
    if snapshot then
        lib.emitClient(player, lib.CLIENT_EVENT.ECS_SYNC, { mode = game.mode.id, batch = snapshot, snapshot = true })
    end
end

---@param game Game
---@param player integer
function gameEcs.removePlayer(game, player)
    local attached = game.ecs
    if attached then
        attached.handle.removePlayer(player)
    end
end

---@param game Game
---@param def EcsDef
---@param ... any
function gameEcs.emit(game, def, ...)
    local attached = game.ecs
    if attached then
        attached.handle.emit(def, ...)
    end
end

---@param game Game
---@param def EcsDef
---@param ... any
function gameEcs.emitNow(game, def, ...)
    local attached = game.ecs
    if attached then
        attached.handle.emitNow(def, ...)
    end
end

---@param game Game
---@param player integer
---@param def EcsDef
---@param ... any
function gameEcs.emitForPlayer(game, player, def, ...)
    local attached = game.ecs
    if attached == nil then return end

    local entity = attached.world:find(core.Player, 'serverId', player)
    attached.handle.emit(def, player, entity or false, ...)
end

---@param game Game
function gameEcs.destroy(game)
    local attached = game.ecs
    if attached == nil then return end

    game.ecs = nil
    attached.world:dispose()
end

---@param gameId integer
---@return EcsPublicWorld?
function ecs.worldOfGame(gameId)
    local game = games[gameId]
    local attached = game and game.ecs
    return attached and attached.world
end

---@param player integer|string
---@return EcsPublicWorld?
function ecs.worldOf(player)
    local game = playerToGame[toPlayer(player)]
    local attached = game and game.ecs
    return attached and attached.world
end

return gameEcs
