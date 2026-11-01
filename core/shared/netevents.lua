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
        ROCKET_VEHICLE_PICKED = {
            name = 'pocus_framework:server:rocketVehiclePicked',
            payload = { index = 'integer' },
        },
        PROPHUNT_PROP_PICKED = {
            name = 'pocus_framework:server:prophuntPropPicked',
            payload = { index = 'integer', variation = 'integer' },
        },
        PROPHUNT_PLACED = {
            name = 'pocus_framework:server:prophuntPlaced',
            payload = { placed = 'boolean', heading = 'number' },
        },
        PROPHUNT_SHOT = {
            name = 'pocus_framework:server:prophuntShot',
            payload = { target = 'integer' },
        },
        PROPHUNT_TAUNT = {
            name = 'pocus_framework:server:prophuntTaunt',
            payload = { sound = 'integer' },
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
        MONEY_UPDATED = {
            name = 'pocus_framework:client:moneyUpdated',
            payload = { wallet = 'string', money = 'number' },
        },
        WALLET_CHANGED = {
            name = 'pocus_framework:client:walletChanged',
            payload = { wallet = 'string?', money = 'number?' },
        },
        GAME_STATE = {
            name = 'pocus_framework:client:gameState',
            payload = { mode = 'string?', label = 'string?', state = 'string?', round = 'integer?', rounds = 'integer?', timeLeft = 'number?', team = 'string?', teams = 'table?', scoreLimit = 'integer?', hud = 'boolean?', firstPerson = 'boolean?', data = 'table?', group = 'string?', noWeaponDamage = 'boolean?', damageMultiplier = 'number?', friendlyFire = 'boolean?', options = 'table?' },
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
            payload = { outcome = 'string', label = 'string', xp = 'integer', money = 'integer', position = 'integer?' },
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
        TRON_STATE = {
            name = 'pocus_framework:client:tronState',
            payload = { running = 'boolean?', riders = 'table?', lives = 'table?', ready = 'table?', pickups = 'table?', zoneElapsed = 'number?', timeLeft = 'number?' },
        },
        TRON_CRASHED = {
            name = 'pocus_framework:client:tronCrashed',
            payload = {},
        },
        TRON_POWERUP = {
            name = 'pocus_framework:client:tronPowerup',
            payload = { kind = 'string' },
        },
        SUMO_STATE = {
            name = 'pocus_framework:client:sumoState',
            payload = { running = 'boolean?', round = 'integer?', rounds = 'integer?', players = 'table?', alive = 'table?', wins = 'table?', zoneElapsed = 'number?', timeLeft = 'number?' },
        },
        SUMO_ROUND_ENDED = {
            name = 'pocus_framework:client:sumoRoundEnded',
            payload = { winner = 'integer?' },
        },
        ROCKET_STATE = {
            name = 'pocus_framework:client:rocketState',
            payload = { running = 'boolean?', overtime = 'boolean?', timeLeft = 'number?', ball = 'integer?', scores = 'table?', vehicle = 'integer?' },
        },
        ROCKET_GOAL_SCORED = {
            name = 'pocus_framework:client:rocketGoalScored',
            payload = { team = 'string', coords = 'vector3?' },
        },
        ROCKET_OVERTIME_STARTED = {
            name = 'pocus_framework:client:rocketOvertimeStarted',
            payload = {},
        },
        PROPHUNT_STATE = {
            name = 'pocus_framework:client:prophuntState',
            payload = { running = 'boolean?', hiding = 'boolean?', round = 'integer?', rounds = 'integer?', hideLeft = 'number?', timeLeft = 'number?', sides = 'table?', props = 'table?', found = 'table?', wins = 'table?' },
        },
        PROPHUNT_TAUNTED = {
            name = 'pocus_framework:client:prophuntTaunted',
            payload = { player = 'integer', sound = 'integer' },
        },
        PROPHUNT_HIT = {
            name = 'pocus_framework:client:prophuntHit',
            payload = { target = 'integer', hunter = 'integer' },
        },
        XP_UPDATED = {
            name = 'pocus_framework:client:xpUpdated',
            payload = { xp = 'number', level = 'integer', levelXp = 'number', nextLevelXp = 'number' },
        },
        CREW_UPDATED = {
            name = 'pocus_framework:client:crewUpdated',
            payload = { crew = 'table?' },
        },
        PLAYER_IDENTIFIED = {
            name = 'pocus_framework:client:playerIdentified',
            payload = { serverId = 'number', permanentId = 'integer' },
        },
        PLAYER_REMOVED = {
            name = 'pocus_framework:client:playerRemoved',
            payload = { serverId = 'number' },
        },
        WEAPONS_RECEIVED = {
            name = 'pocus_framework:client:receiveWeapons',
            payload = { weapons = 'table' },
        },
        WEAPON_ADDED = {
            name = 'pocus_framework:client:weaponAdded',
            payload = { weaponHash = 'string', attachments = 'table' },
        },
        WEAPON_REMOVED = {
            name = 'pocus_framework:client:weaponRemoved',
            payload = { weaponHash = 'string' },
        },
        WEAPON_ATTACHMENTS_UPDATED = {
            name = 'pocus_framework:client:weaponAttachmentsUpdated',
            payload = { weaponHash = 'string', attachments = 'table', ownedAttachments = 'table?' },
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
        GET_MY_CREW = {
            name = 'pocus_framework:server:GetMyCrew',
            args = {},
            returns = '{ name: string, public: boolean, members: integer[] }?',
        },
        GET_SCOREBOARD = {
            name = 'pocus_framework:server:getScoreboard',
            args = {},
            returns = '{ title: string, rows: ScoreboardRow[] }',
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
        GET_PLAYER_MONEY = {
            name = 'pocus_framework:server:getPlayerMoney',
            args = { { 'wallet', 'string' } },
            returns = 'number?',
        },
        USE_QUICK_ACTION = {
            name = 'pocus_framework:server:useQuickAction',
            args = { { 'action', 'string' } },
            returns = 'boolean',
        },
        PURCHASE_WEAPON = {
            name = 'pocus_framework:purchaseWeapon',
            args = { { 'weaponHash', 'string' } },
            returns = 'boolean',
        },
        UPDATE_WEAPON_ATTACHMENTS = {
            name = 'pocus_framework:updateWeaponAttachments',
            args = { { 'weaponHash', 'string' }, { 'attachments', 'table' } },
            returns = 'boolean',
        },
        PURCHASE_ATTACHMENT = {
            name = 'pocus_framework:purchaseAttachment',
            args = { { 'weaponHash', 'string' }, { 'attachmentType', 'string' }, { 'attachmentHash', 'string|integer' } },
            returns = 'boolean',
        },
    },
}
