local identity = require('core.server.identity')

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

lib.callback.register(lib.CALLBACK.GET_PLAYERS, function()
    ---@type table<string, integer?>
    local players = {}
    local allPlayers = GetPlayers()
    for i = 1, #allPlayers do
        local playerId = allPlayers[i]
        players[playerId] = identity.getPermanentId(playerId)
    end
    return players
end)
