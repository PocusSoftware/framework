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

return {
    GetPlayerWeapons = GetPlayerWeapons,
}
