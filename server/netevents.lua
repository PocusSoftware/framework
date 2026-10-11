--- Payload shapes for client to server net events (checked by lib.onServer) and the
--- arguments of server callbacks (checked by lib.callback.register).
--- tools/gen_types.lua turns this file into types/netevents.lua for the editor.
--- Field and argument types: integer, number, string, boolean, vector3, table, or a union
--- like 'string|number'. A trailing `?` means optional. `returns` is a LuaLS type used by
--- the editor only. Keep this file plain Lua 5.4.
return {
    events = {
        ['pocus_framework:server:recoilToggled'] = {
            class = 'RecoilToggle',
            fields = { enabled = 'boolean' },
        },
        ['pocus_framework:server:setCustomBucket'] = {
            class = 'CustomBucketRequest',
            fields = { bucket = 'number' },
        },
        ['pocus_framework:server:playerDied'] = {
            class = 'PlayerDied',
            fields = {},
        },
        ['pocus_framework:server:playerSpawned'] = {
            class = 'PlayerSpawned',
            fields = {},
        },
        ['pocus_framework:server:entityDamaged'] = {
            class = 'EntityDamaged',
            fields = { victimNetId = 'integer', hitCoords = 'vector3' },
        },
    },

    callbacks = {
        ['pocus_framework:server:GetPlayers'] = {
            args = {},
            returns = 'table<string, integer?>',
        },
        ['pocus_framework:server:GetMyCrew'] = {
            args = {},
            returns = '{ name: string, public: boolean, members: integer[] }?',
        },
        ['pocus_framework:server:getAppearance'] = {
            args = {},
            returns = 'AppearanceData|false',
        },
        ['pocus_framework:server:getPlayerMoney'] = {
            args = {},
            returns = 'number',
        },
        ['pocus_framework:purchaseWeapon'] = {
            args = { { 'weaponHash', 'string' } },
            returns = 'boolean',
        },
        ['pocus_framework:updateWeaponAttachments'] = {
            args = { { 'weaponHash', 'string' }, { 'attachments', 'table' } },
            returns = 'boolean',
        },
        ['pocus_framework:purchaseAttachment'] = {
            args = { { 'weaponHash', 'string' }, { 'attachmentType', 'string' }, { 'attachmentHash', 'string|number' } },
            returns = 'boolean',
        },
    },
}
