---@type table<string, table>
local statsCache = {}

---@type table<string, table>
local weaponsCache = {}

---@type table<string, table|false>
local appearanceCache = {}

---@param license string
---@param playerName? string
---@return table
local function getStats(license, playerName)
    if not statsCache[license] then
        local raw = GetResourceKvpString('stats:' .. license)
        statsCache[license] = raw and json.decode(raw) or {
            name = playerName or 'Unknown',
            kills = 0,
            deaths = 0,
            money = 2000,
            xp = 0,
        }
    end
    return statsCache[license]
end

---@param license string
---@param playerName string
local function createStats(license, playerName)
    if statsCache[license] then return end
    if GetResourceKvpString('stats:' .. license) then return end
    statsCache[license] = {
        name = playerName or 'Unknown',
        kills = 0,
        deaths = 0,
        money = 2000,
        xp = 0,
    }
    SetResourceKvp('stats:' .. license, json.encode(statsCache[license]))
end

---@param license string
local function flushStats(license)
    if statsCache[license] then
        SetResourceKvp('stats:' .. license, json.encode(statsCache[license]))
    end
end

---@param license string
local function unloadStats(license)
    flushStats(license)
    statsCache[license] = nil
end

---@param license string
---@return table
local function getWeapons(license)
    if not weaponsCache[license] then
        local raw = GetResourceKvpString('weapons:' .. license)
        weaponsCache[license] = raw and json.decode(raw) or {}
    end
    return weaponsCache[license]
end

---@param license string
---@param weapons table
local function setWeapons(license, weapons)
    weaponsCache[license] = weapons
    SetResourceKvp('weapons:' .. license, json.encode(weapons))
end

---@param license string
local function unloadWeapons(license)
    if weaponsCache[license] then
        SetResourceKvp('weapons:' .. license, json.encode(weaponsCache[license]))
    end
    weaponsCache[license] = nil
end

---@param license string
---@return table|false
local function getAppearance(license)
    if appearanceCache[license] == nil then
        local raw = GetResourceKvpString('appearance:' .. license)
        appearanceCache[license] = raw and json.decode(raw) or false
    end
    return appearanceCache[license]
end

---@param license string
---@param data table
local function setAppearance(license, data)
    appearanceCache[license] = data
    SetResourceKvp('appearance:' .. license, json.encode(data))
end

---@param license string
local function unloadAppearance(license)
    appearanceCache[license] = nil
end

AddEventHandler('playerDropped', function()
    local license = GetLicense(tostring(source))
    if not license then return end
    unloadStats(license)
    unloadWeapons(license)
    unloadAppearance(license)
end)

return {
    getStats = getStats,
    createStats = createStats,
    flushStats = flushStats,
    unloadStats = unloadStats,
    getWeapons = getWeapons,
    setWeapons = setWeapons,
    unloadWeapons = unloadWeapons,
    getAppearance = getAppearance,
    setAppearance = setAppearance,
    unloadAppearance = unloadAppearance,
}
