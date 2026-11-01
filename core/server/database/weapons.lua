local functions = require('core.server.database.functions')

---@type table<string, table>
local cache = {}

---@param license string
---@return table
local function getWeapons(license)
    if not cache[license] then
        local raw = GetResourceKvpString('weapons:' .. license)
        cache[license] = raw and json.decode(raw) or {}
    end
    return cache[license]
end

---@param license string
---@param weapons table
local function setWeapons(license, weapons)
    cache[license] = weapons
    SetResourceKvpNoSync('weapons:' .. license, json.encode(weapons))
    functions.scheduleFlush()
end

---@param license string
local function unloadWeapons(license)
    if cache[license] then
        SetResourceKvpNoSync('weapons:' .. license, json.encode(cache[license]))
    end
    cache[license] = nil
end

---@param source integer
local function OnPlayerDropped(source)
    local license = GetLicense(tostring(source))
    if not license then return end
    unloadWeapons(license)
    FlushResourceKvp()
end

---@class WeaponData
---@field ammo? integer
---@field durability? number
---@field components? string[]
---@field tint? integer

---@alias PlayerWeapons table<string, WeaponData>

---@param source number
---@return PlayerWeapons
local function GetPlayerWeapons(source)
    if not source or source == 0 then return {} end
    local license = GetLicense(tostring(source))
    if not license then return {} end
    return getWeapons(license)
end

---@param source number
---@param weapons PlayerWeapons
---@return boolean
local function SavePlayerWeapons(source, weapons)
    if not source or source == 0 then return false end
    local license = GetLicense(tostring(source))
    if not license then return false end
    setWeapons(license, weapons)
    return true
end

return {
    GetPlayerWeapons = GetPlayerWeapons,
    SavePlayerWeapons = SavePlayerWeapons,
    OnPlayerDropped = OnPlayerDropped,
}
