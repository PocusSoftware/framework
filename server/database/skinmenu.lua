---@class AppearanceData
---@field [string] any

---@class AppearanceRecord
---@field appearance_data string

---@param source integer
---@param appearanceData AppearanceData
local function savePlayerAppearance(source, appearanceData)
    local identifier = GetLicense(tostring(source))

    if not identifier then
        return false, 'Could not get player identifier'
    end

    local appearanceJson = json.encode(appearanceData)

    MySQL.insert(
        'INSERT INTO player_appearances (identifier, appearance_data, created_at) VALUES (?, ?, NOW()) ON DUPLICATE KEY UPDATE appearance_data = ?, updated_at = NOW()',
        {
            identifier,
            appearanceJson,
            appearanceJson,
        }, function(result)
            if result then
                TriggerClientEvent('ox_lib:notify', source, {
                    title = 'Success',
                    description = 'Appearance saved successfully!',
                    type = 'success',
                })
            else
                TriggerClientEvent('ox_lib:notify', source, {
                    title = 'Error',
                    description = 'Failed to save appearance',
                    type = 'error',
                })
            end
        end)
end

---@param source integer|string
---@param isLicense boolean|nil
---@return AppearanceData|false
local function loadPlayerAppearance(source, isLicense)
    ---@type string|nil
    local identifier

    if isLicense then
        if type(source) ~= 'string' then
            return false
        end

        identifier = source
    else
        if type(source) ~= 'number' then
            return false
        end

        local src = source
        identifier = GetLicense(tostring(src))

        if not identifier then
            identifier = GetPlayerIdentifier(tostring(src), 0)

            if not identifier then
                return false
            end
        end
    end

    ---@type AppearanceRecord|nil
    local result = MySQL.single.await(
        'SELECT appearance_data FROM player_appearances WHERE identifier = ?', {
            identifier,
        })

    if result and result.appearance_data then
        ---@type AppearanceData
        local decoded = json.decode(result.appearance_data)
        return decoded
    end

    return false
end

return {
    savePlayerAppearance = savePlayerAppearance,
    loadPlayerAppearance = loadPlayerAppearance,
}
