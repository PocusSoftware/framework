--- Names and payload shapes of every pocus_framework net event and server callback.
--- tools/gen_types.lua turns this file into lib/shared/netnames.lua (the lib.SERVER_EVENT,
--- lib.CLIENT_EVENT and lib.CALLBACK enums) and types/netevents.lua (editor types).
---
--- A type is a string: integer, number, string, boolean, vector3, vector4, table, or a
--- union like 'string|number'. A trailing `?` makes it optional. A table of fields
--- instead of a string describes a nested object. `returns` is a LuaLS type used by the
--- editor only. Keep this file plain Lua 5.4.
return {
    -- Client to server: lib.emitServer on the client, lib.onServer on the server.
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
            -- Clothing.SanitizeAppearance checks the contents.
            payload = { appearance = 'table' },
        },
        -- Sent by lib/client/telemetry.lua, which also runs in resources that don't load
        -- this file, so it repeats the name. tests/telemetry.lua keeps the two in sync.
        CLIENT_ERROR = {
            name = 'pocus_framework:server:clientError',
            payload = { resource = 'string', trace = 'string' },
        },
    },

    -- Server to client: lib.emitClient on the server, lib.onClient on the client.
    -- Checked when the server sends them, so a bad payload errors on the server console.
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
            -- serverId comes from `source`, permanentId from KVP (always an integer).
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

    -- Server callbacks: lib.callback.register on the server, .await / .trigger on the client.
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
