local function CreatePlayerSkills(source)
    local license = GetLicense(source)
    MySQL.insert('INSERT INTO stats (identifier, name) VALUES (?, ?)', {
        license,
        GetPlayerName(source),
    })
end

return {
    CreatePlayerSkills = CreatePlayerSkills,
}
