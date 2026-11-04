return {
    client = {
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
        WEAPONS_RECEIVED = {
            name = 'pocus_framework:client:receiveWeapons',
            payload = { weapons = 'table' },
        },
    },

    callbacks = {
        PURCHASE_WEAPON = {
            name = 'pocus_framework:purchaseWeapon',
            args = { { 'weaponHash', 'string' } },
            returns = 'boolean',
        },
        PURCHASE_ATTACHMENT = {
            name = 'pocus_framework:purchaseAttachment',
            args = { { 'weaponHash', 'string' }, { 'attachmentType', 'string' }, { 'attachmentHash', 'string|integer' } },
            returns = 'boolean',
        },
        UPDATE_WEAPON_ATTACHMENTS = {
            name = 'pocus_framework:updateWeaponAttachments',
            args = { { 'weaponHash', 'string' }, { 'attachments', 'table' } },
            returns = 'boolean',
        },
    },
}
