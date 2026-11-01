local modes = require('core.server.gamemodes.modes')
local games = require('core.server.gamemodes.games')

lib.addCommand('join', {
    help = lib.locale('commands.join.help'),
    params = {
        {
            name = 'gamemode',
            type = 'string',
            help = lib.locale('commands.join.gamemode_help'),
        },
    },
}, function(source, args)
    print(('player %s wants to join gamemode %s'):format(source, args.gamemode))

    modes.leave(source)
    modes.join(args.gamemode, source)
end)

lib.callback.register(lib.CALLBACK.GET_GAMEMODES, function(source)
    local listings, current = modes.list(source)
    return { modes = listings, current = current }
end)

lib.onServer(lib.SERVER_EVENT.GAMEMODE_PICKED, function(source, payload)
    if not modes.getMode(payload.id) then return end

    modes.leave(source)
    modes.join(payload.id, source)
end)

lib.onServer(lib.SERVER_EVENT.GAMEMODE_LEFT, function(source)
    modes.leave(source)
end)

lib.addCommand('leave', {
    help = lib.locale('commands.leave.help'),
}, function(source)
    print(('player %s wants to leave gamemode'):format(source))

    local gameId = games.getFromPlayer(source)
    if gameId == nil then
        print(('player %s is not in a game'):format(source))
        return
    end

    print(('player %s is leaving game %s'):format(source, gameId))
    games.leave(source)
end)

-- TEMP: lets two testers share a team or try roles until a mode does it itself.
lib.addCommand('setteam', {
    help = lib.locale('commands.setteam.help'),
    restricted = true,
    params = {
        { name = 'target', type = 'playerId', help = lib.locale('commands.setteam.target_help') },
        { name = 'team', type = 'string', help = lib.locale('commands.setteam.team_help') },
    },
}, function(source, args)
    if not games.setTeam(args.target, args.team) then
        lib.notify(source, { title = lib.locale('gamemodes.team_title'), description = lib.locale('gamemodes.team_invalid', args.team), type = 'error' })
    end
end)

-- TEMP: see setteam.
lib.addCommand('setrole', {
    help = lib.locale('commands.setrole.help'),
    restricted = true,
    params = {
        { name = 'target', type = 'playerId', help = lib.locale('commands.setrole.target_help') },
        { name = 'role', type = 'string', help = lib.locale('commands.setrole.role_help'), optional = true },
    },
}, function(source, args)
    if not games.setRole(args.target, args.role) then
        lib.notify(source, { title = lib.locale('gamemodes.role_title'), description = lib.locale('gamemodes.not_in_game'), type = 'error' })
    end
end)

local TEST_ZONE_RADIUS <const> = 5.0
local TEST_ZONE_LIFETIME <const> = 60000

-- TEMP: spawns a player with spawn options until a mode uses them (Prophunt, TTT).
lib.addCommand('spawntest', {
    help = lib.locale('commands.spawntest.help'),
    restricted = true,
    params = {
        { name = 'target', type = 'playerId', help = lib.locale('commands.spawntest.target_help') },
        { name = 'model', type = 'string', help = lib.locale('commands.spawntest.model_help'), optional = true },
        { name = 'health', type = 'number', help = lib.locale('commands.spawntest.health_help'), optional = true },
        { name = 'armour', type = 'number', help = lib.locale('commands.spawntest.armour_help'), optional = true },
        { name = 'flags', type = 'string', help = lib.locale('commands.spawntest.flags_help'), optional = true },
    },
}, function(_, args)
    local ped = GetPlayerPed(tostring(args.target))
    local position = GetEntityCoords(ped)
    local flags = args.flags or ''
    lib.emitClient(args.target, lib.CLIENT_EVENT.SPAWN, {
        coords = vec4(position.x, position.y, position.z, GetEntityHeading(ped)),
        model = args.model ~= '-' and args.model or nil,
        health = args.health and math.floor(args.health),
        armour = args.armour and math.floor(args.armour),
        invincible = flags:find('i') ~= nil,
        frozen = flags:find('f') ~= nil,
    })
end)

-- TEMP: a zone in the caller's routing bucket, to check that players in other buckets do not
-- trigger it. Removed after a minute.
lib.addCommand('zonetest', {
    help = lib.locale('commands.zonetest.help'),
    restricted = true,
}, function(source)
    local src = tostring(source)
    local bucket = GetPlayerRoutingBucket(src)

    local function notify(entity, key)
        local owner = NetworkGetEntityOwner(entity)
        if owner > 0 and GetPlayerPed(tostring(owner)) == entity then
            lib.notify(source, { title = 'zonetest', description = lib.locale(key, GetPlayerName(tostring(owner)), bucket), type = 'info' })
        end
    end

    local zone = lib.colshapes.newSphere({
        coords = GetEntityCoords(GetPlayerPed(src)),
        radius = TEST_ZONE_RADIUS,
        bucket = bucket,
        onEnter = function(entity) notify(entity, 'commands.zonetest.entered') end,
        onExit = function(entity) notify(entity, 'commands.zonetest.exited') end,
    })
    lib.notify(source, { title = 'zonetest', description = lib.locale('commands.zonetest.created', bucket), type = 'info' })

    SetTimeout(TEST_ZONE_LIFETIME, function()
        zone:remove()
    end)
end)

exports('registerGamemode', modes.register)
exports('joinGamemode', modes.join)
exports('leaveGamemode', modes.leave)
exports('endGame', games.endGame)
exports('spawnGameVehicle', games.spawnVehicle)
exports('getGameVehicles', games.getVehicles)
exports('deleteGameVehicle', games.deleteVehicle)
exports('getPlayerTeam', games.getTeam)
exports('setPlayerTeam', games.setTeam)
exports('getTeamPlayers', games.getTeamPlayers)
exports('getTeamScore', games.getTeamScore)
exports('addTeamScore', games.addTeamScore)
exports('setPlayerRole', games.setRole)
exports('getPlayerRole', games.getRole)
exports('getPlayersWithRole', games.getPlayersWithRole)
exports('creditGameDeath', games.creditDeath)
