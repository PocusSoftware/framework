return {
    server = {
        RECOIL_TOGGLED = {
            name = 'pocus_framework:server:recoilToggled',
            payload = { enabled = 'boolean' },
        },
        SET_CUSTOM_BUCKET = {
            name = 'pocus_framework:server:setCustomBucket',
            payload = { bucket = 'number' },
        },
        PLAYER_SPAWNED = {
            name = 'pocus_framework:server:playerSpawned',
            payload = {},
        },
        SAVE_APPEARANCE = {
            name = 'pocus_framework:server:saveAppearance',
            payload = { appearance = 'table' },
        },
        GAMEMODE_PICKED = {
            name = 'pocus_framework:server:gamemodePicked',
            payload = { id = 'string' },
        },
        GAMEMODE_LEFT = {
            name = 'pocus_framework:server:gamemodeLeft',
            payload = {},
        },
        CLIENT_ERROR = {
            name = 'pocus_framework:server:clientError',
            payload = { resource = 'string', trace = 'string' },
        },
    },

    client = {
        SPAWN = {
            name = 'pocus_framework:client:spawn',
            payload = { coords = 'vector3|vector4', loadout = 'table?', showCountdown = 'boolean?', noCrits = 'boolean?', vehicle = 'integer?', model = 'string?', health = 'integer?', armour = 'integer?', invincible = 'boolean?', frozen = 'boolean?' },
        },
        VEHICLE_REPLACED = {
            name = 'pocus_framework:client:vehicleReplaced',
            payload = { vehicle = 'integer' },
        },
        DAMAGE_TAKEN = {
            name = 'pocus_framework:client:damageTaken',
            payload = { damage = 'integer' },
        },
        DAMAGE_DEALT = {
            name = 'pocus_framework:client:damageDealt',
            payload = { damage = 'number', hitType = 'string', hitCoords = 'vector3' },
        },
        ECS_SYNC = {
            name = 'pocus_framework:client:ecsSync',
            payload = { mode = 'string', batch = 'table', snapshot = 'boolean?' },
        },
        GAME_STATE = {
            name = 'pocus_framework:client:gameState',
            payload = { mode = 'string?', label = 'string?', state = 'string?', round = 'integer?', rounds = 'integer?', timeLeft = 'number?', team = 'string?', teams = 'table?', scoreLimit = 'integer?', hud = 'boolean?', firstPerson = 'boolean?', data = 'table?', group = 'string?', noWeaponDamage = 'boolean?', damageMultiplier = 'number?', friendlyFire = 'boolean?', options = 'table?' },
        },
        PICKUP_COLLECTED = {
            name = 'pocus_framework:client:pickupCollected',
            payload = { id = 'integer', kind = 'string', weapon = 'string?' },
        },
        LOADOUT_SET = {
            name = 'pocus_framework:client:loadoutSet',
            payload = { loadout = 'table' },
        },
        GAME_ROLE_ASSIGNED = {
            name = 'pocus_framework:client:gameRoleAssigned',
            payload = { role = 'string?' },
        },
        GAME_ROLE_REVEALED = {
            name = 'pocus_framework:client:gameRoleRevealed',
            payload = { player = 'integer', role = 'string' },
        },
        GAME_RESULT = {
            name = 'pocus_framework:client:gameResult',
            payload = { outcome = 'string', label = 'string', position = 'integer?', extensions = 'table?' },
        },
        GAME_LOBBY = {
            name = 'pocus_framework:client:gameLobby',
            payload = { label = 'string?', timeLeft = 'number?' },
        },
        GAME_QUEUE = {
            name = 'pocus_framework:client:gameQueue',
            payload = { label = 'string?', queued = 'integer?', required = 'integer?' },
        },
        KILL_CONFIRMED = {
            name = 'pocus_framework:client:killConfirmed',
            payload = { victim = 'string' },
        },
        GAME_ROUND = {
            name = 'pocus_framework:client:gameRound',
            payload = { round = 'integer', rounds = 'integer' },
        },
        PLAYER_IDENTIFIED = {
            name = 'pocus_framework:client:playerIdentified',
            payload = { serverId = 'integer', permanentId = 'integer' },
        },
        PLAYER_REMOVED = {
            name = 'pocus_framework:client:playerRemoved',
            payload = { serverId = 'integer' },
        },
        ZONE_ENTERED = {
            name = 'pocus_framework:client:zoneEntered',
            payload = {},
        },
        ZONE_EXITED = {
            name = 'pocus_framework:client:zoneExited',
            payload = {},
        },
    },

    callbacks = {
        GET_PLAYERS = {
            name = 'pocus_framework:server:GetPlayers',
            args = {},
            returns = 'table<string, integer?>',
        },
        GET_SCOREBOARD = {
            name = 'pocus_framework:server:getScoreboard',
            args = { { 'page', 'integer?' } },
            returns = 'ScoreboardData',
        },
        GET_GAMEMODES = {
            name = 'pocus_framework:server:getGamemodes',
            args = {},
            returns = '{ modes: GameModeListing[], current: string? }',
        },
        GET_APPEARANCE = {
            name = 'pocus_framework:server:getAppearance',
            args = {},
            returns = 'AppearanceData|false',
        },
    },
}
