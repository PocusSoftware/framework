local store = elib.require('server.database.store')

---@class AppearanceData
---@field [string] any

---@param source integer
---@param appearanceData AppearanceData
local function savePlayerAppearance(source, appearanceData)
    local identifier = GetLicense(tostring(source))

    if not identifier then
        return false, 'Could not get player identifier'
    end

    store.setAppearance(identifier, appearanceData)

    TriggerClientEvent('ox_lib:notify', source, {
        title = 'Success',
        description = 'Appearance saved successfully!',
        type = 'success',
    })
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

    return store.getAppearance(identifier)
end

return {
    savePlayerAppearance = savePlayerAppearance,
    loadPlayerAppearance = loadPlayerAppearance,
}
