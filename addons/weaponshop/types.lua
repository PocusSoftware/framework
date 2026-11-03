---@meta
---@diagnostic disable: undefined-doc-name

---@class ServerEventNames

---@class ClientEventNames
---@field WEAPONS_RECEIVED 'pocus_framework:client:receiveWeapons'
---@field WEAPON_ADDED 'pocus_framework:client:weaponAdded'
---@field WEAPON_ATTACHMENTS_UPDATED 'pocus_framework:client:weaponAttachmentsUpdated'
---@field WEAPON_REMOVED 'pocus_framework:client:weaponRemoved'

---@class CallbackNames
---@field PURCHASE_ATTACHMENT 'pocus_framework:purchaseAttachment'
---@field PURCHASE_WEAPON 'pocus_framework:purchaseWeapon'
---@field UPDATE_WEAPON_ATTACHMENTS 'pocus_framework:updateWeaponAttachments'

---@class ClientPayload.WeaponsReceived
---@field weapons table

---@class ClientPayload.WeaponAdded
---@field attachments table
---@field weaponHash string

---@class ClientPayload.WeaponAttachmentsUpdated
---@field attachments table
---@field ownedAttachments? table
---@field weaponHash string

---@class ClientPayload.WeaponRemoved
---@field weaponHash string

---@param name never
---@param handler never
function lib.onServer(name, handler) end

---@param name never
---@param payload never
function lib.emitServer(name, payload) end

---@overload fun(name: 'pocus_framework:client:receiveWeapons', handler: fun(payload: ClientPayload.WeaponsReceived))
---@overload fun(name: 'pocus_framework:client:weaponAdded', handler: fun(payload: ClientPayload.WeaponAdded))
---@overload fun(name: 'pocus_framework:client:weaponAttachmentsUpdated', handler: fun(payload: ClientPayload.WeaponAttachmentsUpdated))
---@overload fun(name: 'pocus_framework:client:weaponRemoved', handler: fun(payload: ClientPayload.WeaponRemoved))
---@param name never
---@param handler never
function lib.onClient(name, handler) end

---@overload fun(target: integer|string, name: 'pocus_framework:client:receiveWeapons', payload: ClientPayload.WeaponsReceived)
---@overload fun(target: integer|string, name: 'pocus_framework:client:weaponAdded', payload: ClientPayload.WeaponAdded)
---@overload fun(target: integer|string, name: 'pocus_framework:client:weaponAttachmentsUpdated', payload: ClientPayload.WeaponAttachmentsUpdated)
---@overload fun(target: integer|string, name: 'pocus_framework:client:weaponRemoved', payload: ClientPayload.WeaponRemoved)
---@param target never
---@param name never
---@param payload never
function lib.emitClient(target, name, payload) end

---@overload fun(name: 'pocus_framework:purchaseAttachment', cb: fun(source: integer, weaponHash: string, attachmentType: string, attachmentHash: string|integer): boolean)
---@overload fun(name: 'pocus_framework:purchaseWeapon', cb: fun(source: integer, weaponHash: string): boolean)
---@overload fun(name: 'pocus_framework:updateWeaponAttachments', cb: fun(source: integer, weaponHash: string, attachments: table): boolean)
---@param name never
---@param cb never
function lib.callback.register(name, cb) end

---@overload fun(name: 'pocus_framework:purchaseAttachment', weaponHash: string, attachmentType: string, attachmentHash: string|integer): boolean
---@overload fun(name: 'pocus_framework:purchaseWeapon', weaponHash: string): boolean
---@overload fun(name: 'pocus_framework:updateWeaponAttachments', weaponHash: string, attachments: table): boolean
---@param name never
function lib.callback.await(name, ...) end

---@overload fun(name: 'pocus_framework:purchaseAttachment', cb: fun(result: boolean), weaponHash: string, attachmentType: string, attachmentHash: string|integer)
---@overload fun(name: 'pocus_framework:purchaseWeapon', cb: fun(result: boolean), weaponHash: string)
---@overload fun(name: 'pocus_framework:updateWeaponAttachments', cb: fun(result: boolean), weaponHash: string, attachments: table)
---@param name never
function lib.callback.trigger(name, ...) end
