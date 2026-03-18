if rawget(_G, '__pocus_framework_lib_loaded') then return end
_G.__pocus_framework_lib_loaded = true

local GetCurrentResourceName = GetCurrentResourceName
local LoadResourceFile = LoadResourceFile

local resourceName = GetCurrentResourceName()
local internal = rawget(_G, '__pocus_framework_internal') or {}

_G.__pocus_framework_internal = internal

internal.resourceName = resourceName

local function createEnvironment()
    return setmetatable({}, {
        __index = _G,
    })
end

function internal.getLib()
    local frameworkLib = rawget(_G, 'lib') or {}
    _G.lib = frameworkLib
    return frameworkLib
end

function internal.getState()
    local state = rawget(_G, '__pocus_framework_state') or {}
    state.elib = rawget(_G, 'elib') or state.elib or {}
    state.resourceName = state.resourceName or resourceName

    _G.__pocus_framework_state = state
    _G.elib = state.elib

    return state
end

function internal.getContext()
    local state = internal.getState()

    return {
        internal = internal,
        state = state,
        lib = internal.getLib(),
        elib = state.elib,
        resourceName = state.resourceName,
    }
end

function internal.getRegistry(name)
    assert(type(name) == 'string' and name ~= '', 'registry name must be a non-empty string')

    local registryKey = ('__pocus_framework_%s'):format(name)
    local registry = rawget(_G, registryKey) or {}
    _G[registryKey] = registry

    return registry
end

function internal.loadLibraryChunk(filePath, stackLevel)
    assert(type(filePath) == 'string' and filePath ~= '', 'library file path must be a non-empty string')

    local fileData = LoadResourceFile(resourceName, filePath)
    if not fileData then
        error(('Library file not found at %s'):format(filePath), stackLevel or 2)
    end

    local chunk, err = load(fileData, ('@@%s/%s'):format(resourceName, filePath), 't', createEnvironment())
    if not chunk then
        error(err, stackLevel or 2)
    end

    return chunk
end

local function loadLibraryFile(filePath)
    internal.loadLibraryChunk(filePath, 3)()
end

loadLibraryFile('lib/require.lua')
loadLibraryFile('lib/cache.lua')
