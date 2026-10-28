---@type table<string, integer>
local players = {}
local dbFunctions = require('server.database.functions')
local dbServer = require('server.database.server')

AddEventHandler('playerJoining', function()
    local src = source
    local license = GetPlayerIdentifierByType(src, 'license')
    if license then
        players[license] = src
    end

    local permanentId

    if not dbFunctions.GetPermanentIdNoAutoInsert(src) then
        dbFunctions.CreatePermanentId(src)
        dbServer.CreatePlayerSkills(src)
        permanentId = dbFunctions.GetPermanentId(src)
        if permanentId then
            print('Player ' ..
                src ..
                ' has been assigned a permanent ID: ' .. permanentId)
        else
            print('Player ' .. src .. ' failed to get permanent ID')
        end
    else
        permanentId = dbFunctions.GetPermanentId(src)
    end

    if permanentId then
        lib.emitClient(-1, lib.CLIENT_EVENT.PLAYER_IDENTIFIED, { serverId = src, permanentId = permanentId })
    end
end)

AddEventHandler('playerDropped', function()
    local src = source
    local license = GetPlayerIdentifierByType(src, 'license')
    if license then
        players[license] = nil
    end

    lib.emitClient(-1, lib.CLIENT_EVENT.PLAYER_REMOVED, { serverId = src })
end)

---@param license string|nil
---@return integer|false
function GetPlayerByIdentifier(license)
    if not license then return false end
    return players[license] or false
end

--- Command `playerId` params take the permanent id shown by /id.
---@param id integer
---@return integer?
function lib.resolvePlayerId(id)
    local src = dbFunctions.GetSourceFromPermanentId(id)
    if src and DoesPlayerExist(tostring(src)) then return src end
end

lib.addCommand('id', {
    help = lib.locale('commands.id.help'),
}, function(source)
    local id = dbFunctions.GetPermanentId(source)
    local license = GetLicense(tostring(source))
    local srcid = GetPlayerByIdentifier(license)

    lib.notify(source, {
        title = lib.locale('identifier.title'),
        description = lib.locale('identifier.summary', source, id, srcid),
        type = 'success',
    })
end)

AddEventHandler('onResourceStart', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then return end

    for _, player in pairs(GetPlayers()) do
        local license = GetPlayerIdentifierByType(player, 'license')
        if license then
            -- GetPlayers returns ids as strings; playerJoining stores integers, keep one type.
            players[license] = tonumber(player) --[[@as integer]]
        end
    end
end)
