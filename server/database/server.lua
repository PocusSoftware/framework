---@param source string
local function CreatePlayerSkills(source)
    local src = source
    local license = GetLicense(src)
    if not license then return end

    local existing = GetResourceKvpString('stats:' .. license)
    if existing then return end

    SetResourceKvp('stats:' .. license, json.encode({
        name = GetPlayerName(src) or 'Unknown',
        kills = 0,
        deaths = 0,
        money = 2000,
        xp = 0,
    }))
end

return {
    CreatePlayerSkills = CreatePlayerSkills,
}
