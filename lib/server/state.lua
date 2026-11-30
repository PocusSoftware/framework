local AddEventHandler = AddEventHandler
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

AddEventHandler('playerDropped', function()
    local src = source

    SetTimeout(0, function()
        store[src] = nil
    end)
end)
