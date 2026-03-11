if rawget(_G, '__enty_framework_lib_loaded') then return end

_G.__enty_framework_lib_loaded = true

local elib = rawget(_G, 'elib') or {}
local resourceName = GetCurrentResourceName()
local isServer = IsDuplicityVersion()
local moduleCache = {}
local moduleState = {}
local cacheListeners = {}

_G.elib = elib

local function normalizeModulePath(modulePath)
    return ('%s.lua'):format(modulePath:gsub('%.', '/'))
end

function elib.require(modulePath)
    local cachedModule = moduleCache[modulePath]
    if cachedModule ~= nil then
        return cachedModule
    end

    if moduleState[modulePath] == 'loading' then
        error(('Circular dependency detected while loading %s'):format(modulePath), 2)
    end

    local filePath = normalizeModulePath(modulePath)
    local fileData = LoadResourceFile(resourceName, filePath)
    if not fileData then
        error(('Module %s not found at %s'):format(modulePath, filePath), 2)
    end

    moduleState[modulePath] = 'loading'

    local chunk, err = load(fileData, ('@@%s/%s'):format(resourceName, filePath), 't', setmetatable({}, {
        __index = _G,
    }))

    if not chunk then
        moduleState[modulePath] = nil
        error(err, 2)
    end

    local result = chunk()
    if result == nil then
        result = true
    end

    moduleState[modulePath] = 'loaded'
    moduleCache[modulePath] = result
    return result
end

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
