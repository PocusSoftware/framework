local LoadResourceFile = LoadResourceFile
local elib = _G.elib
local frameworkState = elib.__framework
local resourceName = frameworkState.resourceName
local moduleCache = frameworkState.moduleCache
local moduleState = frameworkState.moduleState

local function normalizeModulePath(modulePath)
    return ('%s.lua'):format(modulePath:gsub('%.', '/'))
end

local function loadModuleChunk(filePath)
    local fileData = LoadResourceFile(resourceName, filePath)
    if not fileData then
        error(('Library file not found at %s'):format(filePath), 4)
    end

    local chunk, err = load(fileData, ('@@%s/%s'):format(resourceName, filePath), 't', setmetatable({}, {
        __index = _G,
    }))
    if not chunk then
        error(err, 4)
    end

    return chunk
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

    moduleState[modulePath] = 'loading'

    local ok, chunkOrErr = pcall(loadModuleChunk, filePath)
    if not ok then
        moduleState[modulePath] = nil
        error(('Failed to load module %s from %s: %s'):format(modulePath, ('@@%s/%s'):format(resourceName, filePath), chunkOrErr), 2)
    end

    local result = chunkOrErr()
    if result == nil then
        result = true
    end

    moduleState[modulePath] = 'loaded'
    moduleCache[modulePath] = result
    return result
end
