local dbFunctions = lib.require('server.database.functions')

---@param source string
---@return string|nil
function GetLicense(source)
    return GetPlayerIdentifierByType(source, 'license')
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
