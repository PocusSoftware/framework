local type = type

local lib = _G.lib

---@class ClientGamemodeHandlers
---@field onEnter? fun(game: ClientPayload.GameState) the player joined a game of this mode
---@field onUpdate? fun(game: ClientPayload.GameState, previous: ClientPayload.GameState) the synced state of that game changed
---@field onLeave? fun(previous: ClientPayload.GameState) the player left it, also when switching to another mode

local gamemode = {}
lib.gamemode = gamemode

---@type table<string, ClientGamemodeHandlers>
local handlersByMode = {}

--- Client side of a mode. The handlers only run for the player's own game, so a mode can keep
--- its threads and listeners off (see lib.activeLoop) while nobody plays it.
---@param ids string|string[] mode ids, e.g. every variant of a group
---@param handlers ClientGamemodeHandlers
function gamemode.registerClient(ids, handlers)
    if type(ids) == 'string' then ids = { ids } end
    for i = 1, #ids do
        assert(not handlersByMode[ids[i]], ('client gamemode %s is registered twice'):format(ids[i]))
        handlersByMode[ids[i]] = handlers
    end
end

--- A value from the mode's `options` table of the player's current game, nil outside a game.
---@param key string
---@return any
function gamemode.option(key)
    local options = lib.cache.game?.options
    return options and options[key]
end

--- Every mode with how many play or queue for it, and the player's current one. Waits for the
--- server, call it from a thread.
---@return { modes: GameModeListing[], current: string? }?
function gamemode.fetch()
    return lib.callback.await(lib.CALLBACK.GET_GAMEMODES)
end

--- Joins the queue of a mode, leaving the current one.
---@param id string
function gamemode.pick(id)
    lib.emitServer(lib.SERVER_EVENT.GAMEMODE_PICKED, { id = id })
end

--- Leaves the current mode or its queue.
function gamemode.leaveCurrent()
    lib.emitServer(lib.SERVER_EVENT.GAMEMODE_LEFT, {})
end

lib.onCache('game', function(game, previous)
    local mode = game?.mode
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
