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
    local identifier = source
    if not isLicense then
        identifier = GetLicense(source)
        if not identifier then
            -- Try alternative identifier methods
            identifier = GetPlayerIdentifier(source, 0)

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


RegisterNetEvent('enty_framework:saveAppearance', function(appearanceData)
    local source = source
    savePlayerAppearance(source, appearanceData)
end)

lib.callback.register('enty_framework:server:getAppearance',
    function(source)
        local result = loadPlayerAppearance(source, false)
        return result
    end)

lib.callback.register('enty_framework:server:requestAppearance',
    function(
        source,
        license)
        return loadPlayerAppearance(license, true)
    end)

RegisterNetEvent('enty_framework:server:setBucket', function(bucket)
    local src = source
    SetPlayerRoutingBucket(src, bucket)
end)
