if rawget(_G, '__enty_framework_require_loaded') then return end
_G.__enty_framework_require_loaded = true

local state = rawget(_G, '__enty_framework_state') or {}
state.elib = rawget(_G, 'elib') or state.elib or {}
state.resourceName = state.resourceName or GetCurrentResourceName()
state.moduleCache = state.moduleCache or {}
state.moduleState = state.moduleState or {}

_G.__enty_framework_state = state
_G.elib = state.elib

local elib = state.elib
local resourceName = state.resourceName
local moduleCache = state.moduleCache
local moduleState = state.moduleState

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
