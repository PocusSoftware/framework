if rawget(_G, '__pocus_framework_cache_loaded') then return end
_G.__pocus_framework_cache_loaded = true

local CreateThread = CreateThread
local GetPlayerServerId = GetPlayerServerId
local GetSelectedPedWeapon = GetSelectedPedWeapon
local IsDuplicityVersion = IsDuplicityVersion
local PlayerId = PlayerId
local PlayerPedId = PlayerPedId
local Wait = Wait

local internal = assert(rawget(_G, '__pocus_framework_internal'), 'pocus framework internals are not initialized')
local context = internal.getContext()
local state = context.state
if state.isServer == nil then
    state.isServer = IsDuplicityVersion()
end
state.cacheListeners = state.cacheListeners or {}

local elib = context.elib
local resourceName = context.resourceName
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
    local cache = {
        resource = resourceName,
    }

    elib.cache = cache
    _G.cache = cache

    function elib.onCache()
        return nil
    end
else
    local function getSelectedWeapon(ped)
        return ped ~= 0 and GetSelectedPedWeapon(ped) or nil
    end

    local cache = {
        ped = PlayerPedId(),
        playerId = PlayerId(),
        resource = resourceName,
        serverId = GetPlayerServerId(PlayerId()),
    }

    cache.weapon = getSelectedWeapon(cache.ped)
    _G.cache = cache

    function elib.onCache(key, handler)
        if not cacheListeners[key] then
            cacheListeners[key] = {}
        end

        cacheListeners[key][#cacheListeners[key] + 1] = handler
        return handler
    end

    local function trackCacheState()
        while true do
            local playerId = PlayerId()
            local ped = PlayerPedId()
            local serverId = GetPlayerServerId(playerId)
            local weapon = getSelectedWeapon(ped)

            setCacheValue(cache, 'playerId', playerId)
            setCacheValue(cache, 'serverId', serverId)
            setCacheValue(cache, 'ped', ped)
            setCacheValue(cache, 'weapon', weapon)

            Wait(100)
        end
    end

    CreateThread(trackCacheState)
end
