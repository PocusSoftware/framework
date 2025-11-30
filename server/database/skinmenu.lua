local function savePlayerAppearance(source, appearanceData)
    local identifier = GetLicense(source)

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

local function loadPlayerAppearance(source, isLicense)
    local src = source
    local identifier = source
    if not isLicense then
        identifier = GetLicense(src)
        if not identifier then
            identifier = GetPlayerIdentifier(src, 0)

            if not identifier then
                return false, 'Could not get player identifier'
            end
        end
    end

    local result = MySQL.single.await(
        'SELECT appearance_data FROM player_appearances WHERE identifier = ?', {
            identifier,
        })

    if result and result.appearance_data then
        local decoded = json.decode(result.appearance_data)
        return decoded
    end

    return false
end

return {
    savePlayerAppearance = savePlayerAppearance,
    loadPlayerAppearance = loadPlayerAppearance,
}
