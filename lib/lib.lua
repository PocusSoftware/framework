if rawget(_G, '__pocus_framework_lib_loaded') then return end
_G.__pocus_framework_lib_loaded = true

local resourceName = GetCurrentResourceName()

local function loadLibraryFile(filePath)
    local fileData = LoadResourceFile(resourceName, filePath)
    if not fileData then
        error(('Library file not found at %s'):format(filePath), 2)
    end

    local chunk, err = load(fileData, ('@@%s/%s'):format(resourceName, filePath), 't', setmetatable({}, {
        __index = _G,
    }))

    if not chunk then
        error(err, 2)
    end

    chunk()
end

loadLibraryFile('lib/require.lua')
loadLibraryFile('lib/cache.lua')
