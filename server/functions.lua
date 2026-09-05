local dbFunctions = require('server.database.functions')

local GetPlayerIdentifierByType = GetPlayerIdentifierByType
local tostring = tostring

---@type table<string, string>
local licenseCache = {}

---@param source string|integer
---@return string|nil
function GetLicense(source)
    local key = tostring(source)
    local license = licenseCache[key]
    if license then return license end

    license = GetPlayerIdentifierByType(source, 'license')
    if license then
        licenseCache[key] = license
    end

    return license
end

---@param source string|integer
function ClearLicenseCache(source)
    licenseCache[tostring(source)] = nil
end

-- add_ace group.admin command.setgroup allow
lib.addCommand('setgroup', {
    restricted = true,
    params = {
        { name = 'targetId', type = 'playerId' },
        { name = 'group', type = 'string' },
    },
}, function(_, args)
    lib.ace.addPrincipal(args.targetId, ('group.%s'):format(args.group))
    print(('Set player %d to group %s'):format(args.targetId, args.group))
end)

lib.callback.register('pocus_framework:server:GetPlayers', function()
    local players = {}
    local allPlayers = GetPlayers()
    for i = 1, #allPlayers do
        local playerId = allPlayers[i]
        players[playerId] = dbFunctions.GetPermanentId(playerId)
    end
    return players
end)
