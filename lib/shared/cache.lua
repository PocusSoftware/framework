local CreateThread = CreateThread
local GetPlayerServerId = GetPlayerServerId
local GetSelectedPedWeapon = GetSelectedPedWeapon
local GetVehiclePedIsIn = GetVehiclePedIsIn
local NetworkIsSessionStarted = NetworkIsSessionStarted
local PlayerId = PlayerId
local PlayerPedId = PlayerPedId
local tostring = tostring
local xpcall = xpcall
local debug_traceback = debug.traceback

local lib = _G.lib
local resourceName, isServer in lib
---@class PocusCache
---@field playerId integer
---@field serverId integer
---@field ped integer
---@field vehicle integer?
---@field loadout string[]?
---@field weapon integer?
---@field game ClientPayload.GameState?
---@field [string] any

---@type table<string, function[]>
local cacheListeners = {}

local function emitCacheChange(key, value, oldValue)
    local listeners = cacheListeners[key]
    if not listeners then return end

    for i = 1, #listeners do
        local ok, err = xpcall(listeners[i], debug_traceback, value, oldValue)
        if not ok then
            CreateThread(function()
                error(("onCache '%s' listener %d failed: %s"):format(tostring(key), i, tostring(err)), 0)
            end)
        end
    end
end

---@param cacheTable table<string, any>
---@param key string
---@param value any
local function setCacheValue(cacheTable, key, value)
    local oldValue = cacheTable[key]
    if oldValue == value then return end

    cacheTable[key] = value
    emitCacheChange(key, value, oldValue)
end

if isServer then
    local cache = {
        resource = resourceName,
    }

    lib.cache = cache

    function lib.onCache(key)
        error(('onCache is not available on the server (key=%s)'):format(tostring(key)), 2)
    end
else
    ---@param ped integer
    ---@return integer? weapon
    ---@return integer? vehicle the one the ped sits in
    local function pedState(ped)
        if ped == 0 then return nil, nil end
        local vehicle = GetVehiclePedIsIn(ped, false)
        return GetSelectedPedWeapon(ped), vehicle ~= 0 and vehicle or nil
    end

    local IDLE_POLL <const> = 500

    local cache = {
        ped = PlayerPedId(),
        playerId = PlayerId(),
        resource = resourceName,
        serverId = NetworkIsSessionStarted() and GetPlayerServerId(PlayerId()) or nil,
    }

    cache.weapon, cache.vehicle = pedState(cache.ped)
    lib.cache = cache

    function lib.onCache(key, handler)
        if not cacheListeners[key] then
            cacheListeners[key] = {}
        end

        cacheListeners[key][#cacheListeners[key] + 1] = handler
        return handler
    end

    function lib.cache.set(key, value)
        setCacheValue(cache, key, value)
    end

    lib.tick.add(function()
        local ped = PlayerPedId()
        local weapon, vehicle = pedState(ped)

        setCacheValue(cache, 'ped', ped)
        setCacheValue(cache, 'weapon', weapon)
        setCacheValue(cache, 'vehicle', vehicle)
        return cache.game == nil and IDLE_POLL or nil
    end, 100)

    lib.tick.add(function()
        if not NetworkIsSessionStarted() then return end

        setCacheValue(cache, 'playerId', PlayerId())
        setCacheValue(cache, 'serverId', GetPlayerServerId(PlayerId()))
        return false
    end, 500)
end
