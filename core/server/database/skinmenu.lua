local functions = require('core.server.database.functions')
local identity = require('core.server.identity')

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

---@param license string
local function unload(license)
    cache[license] = nil
end

---@class AppearanceData
---@field [string] any

---@param source integer
---@param appearanceData PlayerAppearance
---@return boolean saved
local function savePlayerAppearance(source, appearanceData)
    local license = identity.getLicense(source)
    if not license then return false end

    setAppearance(license, appearanceData)
    return true
end

---@param source integer
---@return AppearanceData|false
local function loadPlayerAppearance(source)
    local license = identity.getLicense(source)
    if not license then return false end

    return getAppearance(license)
end

return {
    savePlayerAppearance = savePlayerAppearance,
    loadPlayerAppearance = loadPlayerAppearance,
    unload = unload,
}
