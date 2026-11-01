local stats = require('core.server.database.stats')

---@param source string
local function CreatePlayerSkills(source)
    local src = source
    local license = GetLicense(src)
    if not license then return end
    stats.createStats(license, GetPlayerName(src) or 'Unknown')
end

return {
    CreatePlayerSkills = CreatePlayerSkills,
}
