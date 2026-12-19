local LoadResourceFile = LoadResourceFile
local lib = _G.lib
local resourceName = lib.resourceName
---@type table<string, any>
local moduleCache = {}
---@type table<string, 'loaded'|'loading'>
local moduleState = {}

local function normalizeModulePath(modulePath)
    return ('%s.lua'):format(modulePath:gsub('%.', '/'))
end

local function loadModule(filePath)
    local data = LoadResourceFile(resourceName, filePath)
    if not data then
        error(('module not found: %s'):format(filePath), 2)
    end

    local chunk, err = load(data, ('@@%s/%s'):format(resourceName, filePath))
    if not chunk then
        error(err, 2)
    end

    return chunk
end

function lib.require(modulePath)
    local cached = moduleCache[modulePath]
    if cached ~= nil then return cached end

    if moduleState[modulePath] == 'loading' then
        error(('circular dependency detected: %s'):format(modulePath), 2)
    end

    local filePath = normalizeModulePath(modulePath)
    moduleState[modulePath] = 'loading'

    local ok, chunk = pcall(loadModule, filePath)
    if not ok then
        moduleState[modulePath] = nil
        error(chunk, 2)
    end

    local ok2, result = pcall(chunk)
    if not ok2 then
        moduleState[modulePath] = nil
        error(result, 2)
    end
    if result == nil then result = true end

    moduleState[modulePath] = 'loaded'
    moduleCache[modulePath] = result
    return result
end

_ENV.require = lib.require
