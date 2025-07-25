local function savePlayerAppearance(source, appearanceData)
    local identifier = GetPlayerIdentifier(source, 0)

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


local function loadPlayerAppearance(source)
    local identifier = GetPlayerIdentifier(source, 0)

    if not identifier then
        return false, 'Could not get player identifier'
    end

    MySQL.single(
        'SELECT appearance_data FROM player_appearances WHERE identifier = ?',
        {
            identifier,
        }, function(
            result)
            if result and result.appearance_data then
                return result.appearance_data
            end
        end)

    return false
end


RegisterNetEvent('enty_framework:saveAppearance', function(appearanceData)
    local source = source
    savePlayerAppearance(source, appearanceData)
end)

lib.callback.register('enty_framework:server:getAppearance', function(source)
    return loadPlayerAppearance(source)
end)
