local CreateThread = CreateThread
local GetPlayerServerId = GetPlayerServerId
local GetSelectedPedWeapon = GetSelectedPedWeapon
local IsDuplicityVersion = IsDuplicityVersion
local PlayerId = PlayerId
local PlayerPedId = PlayerPedId
local Wait = Wait

local elib = _G.elib
local frameworkState = elib.__framework
if frameworkState.isServer == nil then
    frameworkState.isServer = IsDuplicityVersion()
end

local resourceName = frameworkState.resourceName
local isServer = frameworkState.isServer
local cacheListeners = frameworkState.cacheListeners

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
    elib.cache = cache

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
