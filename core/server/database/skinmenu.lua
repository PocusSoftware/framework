local functions = require('core.server.database.functions')

---@type table<string, table|false>
local cache = {}

---@param license string
---@return table|false
local function getAppearance(license)
    if cache[license] == nil then
        local raw = GetResourceKvpString('appearance:' .. license)
        cache[license] = raw and json.decode(raw) or false
    end
    return cache[license]
end

---@param license string
---@param data table
local function setAppearance(license, data)
    cache[license] = data
    SetResourceKvpNoSync('appearance:' .. license, json.encode(data))
    functions.scheduleFlush()
end

---@param source integer
local function OnPlayerDropped(source)
    local license = GetLicense(tostring(source))
    if not license then return end
    cache[license] = nil
end

---@class AppearanceData
---@field [string] any

---@param source integer
---@param appearanceData AppearanceData
local function savePlayerAppearance(source, appearanceData)
    local identifier = GetLicense(tostring(source))

    if not identifier then
        return false, 'Could not get player identifier'
    end

    setAppearance(identifier, appearanceData)

    lib.notify(source, {
        title = lib.locale('skinmenu.success_title'),
        description = lib.locale('skinmenu.success'),
        type = 'success',
    })
end

---@param source integer|string
---@param isLicense boolean|nil
---@return AppearanceData|false
local function loadPlayerAppearance(source, isLicense)
    ---@type string|nil
    local identifier

    if isLicense then
        if type(source) ~= 'string' then
            return false
        end

        identifier = source
    else
        if type(source) ~= 'number' then
            return false
        end

        local src = source
        identifier = GetLicense(tostring(src))

        if not identifier then
            identifier = GetPlayerIdentifier(tostring(src), 0)

            if not identifier then
                return false
            end
        end
    end

    return getAppearance(identifier)
end

return {
    savePlayerAppearance = savePlayerAppearance,
    loadPlayerAppearance = loadPlayerAppearance,
    OnPlayerDropped = OnPlayerDropped,
}
