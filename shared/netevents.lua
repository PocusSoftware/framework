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
        PLAYER_DIED = {
            name = 'pocus_framework:server:playerDied',
            payload = {},
        },
        PLAYER_SPAWNED = {
            name = 'pocus_framework:server:playerSpawned',
            payload = {},
        },
        ENTITY_DAMAGED = {
            name = 'pocus_framework:server:entityDamaged',
            payload = { victimNetId = 'integer', hitCoords = 'vector3' },
        },
        SAVE_APPEARANCE = {
            name = 'pocus_framework:server:saveAppearance',
            payload = { appearance = 'table' },
        },
        CLIENT_ERROR = {
            name = 'pocus_framework:server:clientError',
            payload = { resource = 'string', trace = 'string' },
        },
    },

    client = {
        SPAWN = {
            name = 'pocus_framework:client:spawn',
            payload = { coords = 'vector3|vector4', loadout = 'table?', showCountdown = 'boolean?', noCrits = 'boolean?' },
        },
        DAMAGE_DEALT = {
            name = 'pocus_framework:client:damageDealt',
            payload = { damage = 'number', hitType = 'string', hitCoords = 'vector3' },
        },
        MONEY_UPDATED = {
            name = 'pocus_framework:client:moneyUpdated',
            payload = { money = 'number' },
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
        GUN_GAME_WEAPON_UPGRADED = {
            name = 'pocus_framework:client:gunGameWeaponUpgraded',
            payload = { weaponHash = 'string' },
        },
        FIRST_PERSON_LOCKED = {
            name = 'pocus_framework:client:firstPersonLocked',
            payload = {},
        },
        FIRST_PERSON_UNLOCKED = {
            name = 'pocus_framework:client:firstPersonUnlocked',
            payload = {},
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
        GET_APPEARANCE = {
            name = 'pocus_framework:server:getAppearance',
            args = {},
            returns = 'AppearanceData|false',
        },
        GET_PLAYER_MONEY = {
            name = 'pocus_framework:server:getPlayerMoney',
            args = {},
            returns = 'number',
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
