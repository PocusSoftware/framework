local AddEventHandler = AddEventHandler
local Player = Player
local SetTimeout = SetTimeout

local lib = _G.lib

lib.state = {}

---@type table<integer, table<string, unknown>>
local store = {}

---@param src integer
---@param key string
---@return unknown
function lib.state.get(src, key)
    local playerStore = store[src]
    return playerStore and playerStore[key]
end

---@param src integer
---@param key string
---@param val unknown
function lib.state.set(src, key, val)
    local playerStore = store[src]

    if not playerStore then
        playerStore = {}
        store[src] = playerStore
    end

    playerStore[key] = val
end

---@param src integer
---@param key string
---@param val unknown
function lib.state.setShared(src, key, val)
    lib.state.set(src, key, val)
    Player(src).state:set(key, val, true)
end

AddEventHandler('playerDropped', function()
    local src = source

    SetTimeout(0, function()
        store[src] = nil
    end)
end)
