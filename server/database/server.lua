---@param source string
local function CreatePlayerSkills(source)
    local src = source
    local license = GetLicense(src)
    MySQL.insert('INSERT INTO stats (identifier, name) VALUES (?, ?)', {
        license,
        GetPlayerName(src),
    })
end

return {
    CreatePlayerSkills = CreatePlayerSkills,
}
