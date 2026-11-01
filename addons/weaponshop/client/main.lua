local Config = require('addons.weaponshop.shared.config')

local NONE <const> = -1 -- attachment value for an empty slot

local playerWeapons = {}

---@class WeaponAttachments
---@field [string] integer|string

---@class OwnedAttachments
---@field [string] { [string]: boolean }

---@class WeaponData
---@field hash string
---@field attachments WeaponAttachments
---@field ownedAttachments OwnedAttachments

---@param hash string
---@return WeaponData|false
local function getWeaponByHash(hash)
    return playerWeapons[hash] or false
end

---@class AttachmentConfig
---@field label string
---@field hash integer
---@field price integer

---@param hash string
---@return table<string, AttachmentConfig[]> attachment type -> the attachments it offers
local function getWeaponAttachments(hash)
    local groups = Config.WeaponAttachments[hash]
    if groups then return groups end
    return {}
end

---@param weaponHash string
---@param attachments WeaponAttachments
local function applyWeaponAttachments(weaponHash, attachments)
    local weaponHashNum = math.floor(joaat(weaponHash))
    if not HasPedGotWeapon(lib.cache.ped, weaponHashNum, false) then return end

    local weaponAttachments = getWeaponAttachments(weaponHash)
    for _, attachmentData in pairs(weaponAttachments) do
        for _, attachment in pairs(attachmentData) do
            local componentHash = attachment.hash
            if HasPedGotWeaponComponent(lib.cache.ped, weaponHashNum, componentHash) then
                RemoveWeaponComponentFromPed(lib.cache.ped, weaponHashNum, componentHash)
            end
        end
    end

    for _, attachmentHash in pairs(attachments) do
        if attachmentHash and attachmentHash ~= NONE then
            local componentHash = type(attachmentHash) == 'string' and
              math.floor(joaat(attachmentHash)) or attachmentHash
            if DoesWeaponTakeWeaponComponent(weaponHashNum, componentHash) then
                GiveWeaponComponentToPed(lib.cache.ped, weaponHashNum, componentHash)
            end
        end
    end
end

---@param weaponHash string
local function handleAttachmentUpdate(weaponHash)
    local currentWeapon = GetSelectedPedWeapon(lib.cache.ped)
    local weaponHashNum = math.floor(joaat(weaponHash))
    if currentWeapon == weaponHashNum then
        ---@type WeaponData|false
        local weaponData = getWeaponByHash(weaponHash)
        if weaponData?.attachments then
            SetTimeout(50,
                function() applyWeaponAttachments(weaponHash, weaponData?.attachments) end)
        end
    end
end

---@class AttachmentChoice
---@field label string
---@field hash integer|string `NONE` for the empty slot
---@field price integer

---@param weaponData WeaponData
---@param attachmentType string
---@param hash integer|string
---@return boolean
local function ownsAttachment(weaponData, attachmentType, hash)
    local owned = weaponData.ownedAttachments and weaponData.ownedAttachments[attachmentType]
    return owned ~= nil and owned[tostring(hash)] == true
end

---@param weaponHash string
---@param attachmentType string
---@param hash integer|string
---@param cb fun(success: boolean)
local function equipAttachment(weaponHash, attachmentType, hash, cb)
    local weaponData = getWeaponByHash(weaponHash)
    if not weaponData then return cb(false) end

    -- The local state follows WEAPON_ATTACHMENTS_UPDATED, so only the request gets the change.
    local attachments <const> = table.clone(weaponData.attachments or {})
    attachments[attachmentType] = hash
    lib.callback.trigger(lib.CALLBACK.UPDATE_WEAPON_ATTACHMENTS, cb, weaponHash, attachments)
end

---@param weaponHash string
---@param attachmentType string
---@param hash integer|string
---@param cb fun(success: boolean)
local function purchaseAttachment(weaponHash, attachmentType, hash, cb)
    lib.callback.trigger(lib.CALLBACK.PURCHASE_ATTACHMENT, cb, weaponHash, attachmentType, hash)
end

---@param weaponHash string
---@param cb fun(success: boolean)
local function purchaseWeapon(weaponHash, cb)
    lib.callback.trigger(lib.CALLBACK.PURCHASE_WEAPON, cb, weaponHash)
end

--- The shop for any UI (the menu addon, a NUI): what is for sale, what the player owns, and
--- buying and equipping. Purchases are checked and paid on the server.
lib.weaponshop = {
    --- Attachment value of an empty slot.
    NONE = NONE,
    ---@return { hash: string, label: string, price: integer }[]
    weapons = function() return Config.WeaponShop.weapons end,
    attachmentsOf = getWeaponAttachments,
    --- The player's data of an owned weapon, false when not owned.
    owned = getWeaponByHash,
    ownsAttachment = ownsAttachment,
    --- Whether the player's mode opens the shop (`options.weaponShop`).
    ---@return boolean
    isAvailable = function() return lib.gamemode.option('weaponShop') == true end,
    purchaseWeapon = purchaseWeapon,
    purchaseAttachment = purchaseAttachment,
    equipAttachment = equipAttachment,
}

lib.onClient(lib.CLIENT_EVENT.WEAPON_ADDED, function(payload)
    local hash <const> = payload.weaponHash
    ---@type WeaponData
    playerWeapons[hash] = {
        hash = hash,
        attachments = payload.attachments,
        ownedAttachments = {},
    }
end)

lib.onClient(lib.CLIENT_EVENT.WEAPON_REMOVED, function(payload)
    playerWeapons[payload.weaponHash] = nil
end)

lib.onClient(lib.CLIENT_EVENT.WEAPON_ATTACHMENTS_UPDATED, function(payload)
    local hash <const> = payload.weaponHash
    ---@type WeaponData|false
    local weaponData = getWeaponByHash(hash)
    if weaponData then
        weaponData.attachments = payload.attachments
        if payload.ownedAttachments then
            weaponData.ownedAttachments = payload.ownedAttachments
        end
        handleAttachmentUpdate(hash)
    end
end)

lib.onClient(lib.CLIENT_EVENT.WEAPONS_RECEIVED, function(payload)
    playerWeapons = payload.weapons

    for weaponHash, weapon in pairs(playerWeapons) do
        if not weapon.ownedAttachments then
            weapon.ownedAttachments = {}
        end

        local weaponHashNum = math.floor(joaat(weaponHash))
        if not HasPedGotWeapon(lib.cache.ped, weaponHashNum, false) then
            GiveWeaponToPed(lib.cache.ped, weaponHashNum, 255, false, false)
        end

        if weapon.attachments then
            SetTimeout(100, function()
                applyWeaponAttachments(weaponHash, weapon.attachments)
            end)
        end
    end
end)

lib.onCache('weapon', function(weaponHash)
    if not weaponHash then return end

    for hash, weapon in pairs(playerWeapons) do
        ---@type WeaponData
        local weaponData = weapon
        if joaat(hash) == weaponHash then
            applyWeaponAttachments(hash, weaponData.attachments)
            break
        end
    end
end)
