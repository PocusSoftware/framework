local store = elib.require('server.database.store')

---@class WeaponData
---@field ammo? integer
---@field durability? number
---@field components? string[]
---@field tint? integer

---@alias PlayerWeapons table<string, WeaponData>

---@param source number
---@return PlayerWeapons
local function GetPlayerWeapons(source)
    local src = source
    if not src or src == 0 then return {} end
    local license = GetLicense(tostring(src))
    return store.getWeapons(license)
end

---@param source number
---@param weapons PlayerWeapons
---@return boolean
local function SavePlayerWeapons(source, weapons)
    local src = source
    if not src or src == 0 then return false end
    local license = GetLicense(tostring(src))
    store.setWeapons(license, weapons)
    return true
end

return {
    GetPlayerWeapons = GetPlayerWeapons,
    SavePlayerWeapons = SavePlayerWeapons,
}
