if rawget(_G, '__pocus_framework_require_loaded') then return end
_G.__pocus_framework_require_loaded = true

local internal = assert(rawget(_G, '__pocus_framework_internal'), 'pocus framework internals are not initialized')
local context = internal.getContext()
local state = context.state
state.moduleCache = state.moduleCache or {}
state.moduleState = state.moduleState or {}

local elib = context.elib
local resourceName = context.resourceName
local moduleCache = state.moduleCache
local moduleState = state.moduleState

local function normalizeModulePath(modulePath)
    return ('%s.lua'):format(modulePath:gsub('%.', '/'))
end

local function loadModuleChunk(filePath)
    return internal.loadLibraryChunk(filePath, 4)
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
