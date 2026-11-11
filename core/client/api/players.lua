local CreateThread = CreateThread
local pairs = pairs
local tonumber = tonumber

local lib = _G.lib

---@alias PlayerChangeHandler fun(serverId: integer, permId: integer?)

local players = {}
core.players = players

---@type table<integer, integer>
local permIds = {}
---@type PlayerChangeHandler[]
local handlers = {}
---@type table<integer, true>? server ids that dropped while the first snapshot was in flight
local droppedEarly = {}

---@param serverId integer
---@param permId integer?
local function setPermId(serverId, permId)
    if permIds[serverId] == permId then return end

    permIds[serverId] = permId
    for i = 1, #handlers do
        handlers[i](serverId, permId)
    end
end

---@param serverId integer
---@return integer?
function players.permId(serverId)
    return permIds[serverId]
end

---Every identified player, keyed by server id. Shared table, do not mutate it.
---@return table<integer, integer>
function players.all()
    return permIds
end

---@param handler PlayerChangeHandler permId is nil once the player left
---@return PlayerChangeHandler
function players.onChange(handler)
    handlers[#handlers + 1] = handler
    return handler
end

lib.onClient(lib.CLIENT_EVENT.PLAYER_IDENTIFIED, function(payload)
    setPermId(payload.serverId, payload.permanentId)
end)

lib.onClient(lib.CLIENT_EVENT.PLAYER_REMOVED, function(payload)
    if droppedEarly then droppedEarly[payload.serverId] = true end
    setPermId(payload.serverId, nil)
end)

CreateThread(function()
    local snapshot <const> = lib.callback.await(lib.CALLBACK.GET_PLAYERS) or {}
    local dropped <const> = droppedEarly --[[@as table<integer, true>]]

    for key, permId in pairs(snapshot) do
        local serverId <const> = tonumber(key) --[[@as integer]]
        if not permIds[serverId] and not dropped[serverId] then
            setPermId(serverId, permId)
        end
    end

    droppedEarly = nil
end)

exports('getPermanentId', players.permId)
exports('getPermanentIds', players.all)
exports('onPlayerChange', players.onChange)
