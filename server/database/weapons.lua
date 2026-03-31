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
    local raw = GetResourceKvpString('weapons:' .. license)
    if not raw then return {} end

    return json.decode(raw) or {}
end

---@param source number
---@param weapons PlayerWeapons
---@return boolean
local function SavePlayerWeapons(source, weapons)
    local src = source
    if not src or src == 0 then return false end
    local license = GetLicense(tostring(src))

    SetResourceKvp('weapons:' .. license, json.encode(weapons))
    return true
end

return {
    GetPlayerWeapons = GetPlayerWeapons,
    SavePlayerWeapons = SavePlayerWeapons,
}
