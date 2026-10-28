local CreateThread = CreateThread
local GetPlayerServerId = GetPlayerServerId
local GetSelectedPedWeapon = GetSelectedPedWeapon
local NetworkIsSessionStarted = NetworkIsSessionStarted
local PlayerId = PlayerId
local PlayerPedId = PlayerPedId
local Wait = Wait
local tostring = tostring

local lib = _G.lib
local resourceName, isServer in lib
local cacheListeners = {}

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

    lib.cache = cache

    function lib.onCache(key)
        error(('onCache is not available on the server (key=%s)'):format(tostring(key)), 2)
    end
else
    local function getSelectedWeapon(ped)
        return ped ~= 0 and GetSelectedPedWeapon(ped) or nil
    end

    local cache = {
        ped = PlayerPedId(),
        playerId = PlayerId(),
        resource = resourceName,
        -- The player has no server id until the session started, see the thread below.
        serverId = NetworkIsSessionStarted() and GetPlayerServerId(PlayerId()) or nil,
    }

    cache.weapon = getSelectedWeapon(cache.ped)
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

    local function trackCacheState()
        while true do
            local ped = PlayerPedId()
            local weapon = getSelectedWeapon(ped)

            setCacheValue(cache, 'ped', ped)
            setCacheValue(cache, 'weapon', weapon)

            Wait(100)
        end
    end

    CreateThread(trackCacheState)

    CreateThread(function()
        while not NetworkIsSessionStarted() do
            Wait(500)
        end

        -- The local player index can change once the session started.
        setCacheValue(cache, 'playerId', PlayerId())
        setCacheValue(cache, 'serverId', GetPlayerServerId(PlayerId()))
    end)
end
