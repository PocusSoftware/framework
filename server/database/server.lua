local store = elib.require('server.database.store')

---@param source string
local function CreatePlayerSkills(source)
    local src = source
    local license = GetLicense(src)
    if not license then return end
    store.createStats(license, GetPlayerName(src) or 'Unknown')
end

return {
    CreatePlayerSkills = CreatePlayerSkills,
}
