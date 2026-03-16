---@param source string
---@return table
local function GetPlayerWeapons(source)
    local src = source
    if not src or src == 0 then return {} end
    local license = GetLicense(src)
    local result = MySQL.single.await(
        'SELECT weapons_data FROM player_weapons WHERE identifier = ?', {
            license,
        })

    if result and result.weapons_data then
        return json.decode(result.weapons_data)
    end

    return {}
end

---@param source string
---@param weapons table
---@return boolean
local function SavePlayerWeapons(source, weapons)
    local src = source
    if not src or src == 0 then return false end
    local license = GetLicense(src)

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
