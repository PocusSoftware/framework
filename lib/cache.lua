if rawget(_G, '__pocus_framework_cache_loaded') then return end
_G.__pocus_framework_cache_loaded = true

local state = rawget(_G, '__pocus_framework_state') or {}
state.elib = rawget(_G, 'elib') or state.elib or {}
state.resourceName = state.resourceName or GetCurrentResourceName()
if state.isServer == nil then
    state.isServer = IsDuplicityVersion()
end
state.cacheListeners = state.cacheListeners or {}

_G.__pocus_framework_state = state
_G.elib = state.elib

local elib = state.elib
local resourceName = state.resourceName
local isServer = state.isServer
local cacheListeners = state.cacheListeners

local function emitCacheChange(key, value, oldValue)
    local listeners = cacheListeners[key]
    if not listeners then return end

    for i = 1, #listeners do
        listeners[i](value, oldValue)
    end
end

local function setCacheValue(cacheTable, key, value)
    local oldValue = cacheTable[key]
    if oldValue == value then return end

    cacheTable[key] = value
    emitCacheChange(key, value, oldValue)
end

if isServer then
    _G.cache = {
        resource = resourceName,
    }

    function elib.onCache()
        return nil
    end
else
    local cache = {
        ped = PlayerPedId(),
        playerId = PlayerId(),
        resource = resourceName,
        serverId = GetPlayerServerId(PlayerId()),
    }

    cache.weapon = cache.ped ~= 0 and GetSelectedPedWeapon(cache.ped) or nil
    _G.cache = cache

    function elib.onCache(key, handler)
        if not cacheListeners[key] then
            cacheListeners[key] = {}
        end

        cacheListeners[key][#cacheListeners[key] + 1] = handler
        return handler
    end

    CreateThread(function()
        while true do
            local playerId = PlayerId()
            local ped = PlayerPedId()
            local serverId = GetPlayerServerId(playerId)
            local weapon = ped ~= 0 and GetSelectedPedWeapon(ped) or nil

            setCacheValue(cache, 'playerId', playerId)
            setCacheValue(cache, 'serverId', serverId)
            setCacheValue(cache, 'ped', ped)
            setCacheValue(cache, 'weapon', weapon)

            Wait(100)
        end
    end)
end
