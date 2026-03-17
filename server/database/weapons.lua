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
    local result = MySQL.single.await(
        'SELECT weapons_data FROM player_weapons WHERE identifier = ?', {
            license,
        })

    if result and result.weapons_data then
        ---@type PlayerWeapons
        local decoded = json.decode(result.weapons_data)
        return decoded or {}
    end

    return {}
end

---@param source number
---@param weapons PlayerWeapons
---@return boolean
local function SavePlayerWeapons(source, weapons)
    local src = source
    if not src or src == 0 then return false end
    local license = GetLicense(tostring(src))

    MySQL.insert.await([[
        INSERT INTO player_weapons (identifier, weapons_data)
        VALUES (?, ?)
        ON DUPLICATE KEY UPDATE weapons_data = VALUES(weapons_data)
    ]], {
        license,
        json.encode(weapons),
    })

    return true
end

return {
    GetPlayerWeapons = GetPlayerWeapons,
    SavePlayerWeapons = SavePlayerWeapons,
}
