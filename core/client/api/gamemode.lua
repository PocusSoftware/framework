local type = type

local lib = _G.lib

---@class ClientGamemodeHandlers
---@field onEnter? fun(game: ClientPayload.GameState) the player joined a game of this mode
---@field onUpdate? fun(game: ClientPayload.GameState, previous: ClientPayload.GameState) the synced state of that game changed
---@field onLeave? fun(previous: ClientPayload.GameState) the player left it, also when switching to another mode

local gamemode = {}
core.gamemode = gamemode

---@type table<string, ClientGamemodeHandlers>
local handlersByMode = {}

---@param ids string|string[] mode ids, e.g. every variant of a group
---@param handlers ClientGamemodeHandlers
function gamemode.registerClient(ids, handlers)
    if type(ids) == 'string' then ids = { ids } end
    for i = 1, #ids do
        assert(not handlersByMode[ids[i]], ('client gamemode %s is registered twice'):format(ids[i]))
        handlersByMode[ids[i]] = handlers
    end
end

---@param key string
---@return any
function gamemode.option(key)
    local options = lib.cache.game?.options
    return options and options[key]
end

---@param feature string
---@return boolean
function gamemode.isFeatureAllowed(feature)
    return gamemode.option(feature) ~= false
end

---@return { modes: GameModeListing[], current: string? }?
function gamemode.fetch()
    return lib.callback.await(lib.CALLBACK.GET_GAMEMODES)
end

---@param id string
function gamemode.pick(id)
    lib.emitServer(lib.SERVER_EVENT.GAMEMODE_PICKED, { id = id })
end

function gamemode.leaveCurrent()
    lib.emitServer(lib.SERVER_EVENT.GAMEMODE_LEFT, {})
end

lib.onCache('game', function(game, previous)
    ---@type string?
    local mode = game?.mode
    ---@type string?
    local previousMode = previous?.mode

    if previousMode and previousMode ~= mode then
        local handlers = handlersByMode[previousMode]
        if handlers and handlers.onLeave then handlers.onLeave(previous) end
    end

    if not mode then return end

    local handlers = handlersByMode[mode]
    if not handlers then return end

    if previousMode ~= mode then
        if handlers.onEnter then handlers.onEnter(game) end
    elseif handlers.onUpdate then
        handlers.onUpdate(game, previous)
    end
end)

exports('registerClientGamemode', gamemode.registerClient)
exports('getGamemodeOption', gamemode.option)
exports('isFeatureAllowed', gamemode.isFeatureAllowed)
exports('fetchGamemodes', gamemode.fetch)
exports('pickGamemode', gamemode.pick)
exports('leaveCurrentGamemode', gamemode.leaveCurrent)
exports('getCurrentGame', function()
    return lib.cache.game
end)
