local Config = require('shared.config')

local playerWeapons = {}

---@class WeaponAttachments
---@field [string] integer|string

---@class OwnedAttachments
---@field [string] { [string]: boolean }

---@class WeaponData
---@field hash string
---@field attachments WeaponAttachments
---@field ownedAttachments OwnedAttachments

---@class AttachmentValue
---@field label string
---@field value integer|string
---@field price integer|nil
---@field owned boolean|nil

---@class ContextOption
---@field title string
---@field description string
---@field onSelect fun()

---@param hash string
---@return WeaponData|false
local function getWeaponByHash(hash)
    return playerWeapons[hash] or false
end

---@param hash string
---@return string
local function getWeaponLabel(hash)
    for i = 1, #Config.WeaponShop.weapons do
        local weapon = Config.WeaponShop.weapons[i]
        if weapon.hash == hash then return weapon.label end
    end
    return hash
end

---@param hash string
---@return WeaponAttachments
local function getWeaponAttachments(hash)
    local groups = Config.WeaponAttachments[hash]
    if groups then return groups end
    return {}
end

---@param title string
---@param desc string
---@param type string
local function notify(title, desc, type)
    lib.notify({ title = title, description = desc, type = type })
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
        if attachmentHash and attachmentHash ~= -1 then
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

local updateWeaponAttachment
local purchaseWeapon
local purchaseAttachment
local openWeaponShop
local openWeaponAttachments
local openAttachmentSelector

openWeaponShop = function()
    local options = {}
    local optionsSize = 0
    for i = 1, #Config.WeaponShop.weapons do
        local weapon = Config.WeaponShop.weapons[i]
        if playerWeapons[weapon.hash] then
            optionsSize += 1
            options[optionsSize] = {
                title = weapon.label,
                description = lib.locale('weapon_shop.owned_description'),
                onSelect = function() openWeaponAttachments(weapon) end,
            }
        else
            optionsSize += 1
            options[optionsSize] = {
                title = weapon.label,
                description = lib.locale('weapon_shop.price', weapon.price),
                onSelect = function() purchaseWeapon(weapon.hash) end,
            }
        end
    end

    lib.registerContext({
        id = 'weapon_shop',
        title = lib.locale('weapon_shop.title'),
        options = options,
    })
    lib.showContext('weapon_shop')
end

openWeaponAttachments = function(weapon)
    local weaponData = getWeaponByHash(weapon.hash)
    if not weaponData then return end
    local options = {
        {
            title = lib.locale('weapon_shop.go_back'),
            description = lib.locale('weapon_shop.return_to_shop'),
            onSelect = openWeaponShop,
        },
    }
    local optionsSize = 1
    for attachmentType, attachmentData in pairs(getWeaponAttachments(weapon.hash)) do
        local currentValue = weaponData.attachments[attachmentType] or -1
        local values = { { label = 'None', value = -1 } }
        local valuesSize = 1
        for i = 1, #attachmentData do
            local attachment = attachmentData[i]
            local isOwned = weaponData.ownedAttachments and
              weaponData.ownedAttachments[attachmentType] and
              weaponData.ownedAttachments[attachmentType][tostring(attachment.hash)]

            valuesSize += 1
            values[valuesSize] = {
                label = attachment.label,
                value = attachment.hash,
                price = isOwned and 0 or attachment.price,
                owned = isOwned,
            }
        end
        optionsSize += 1
        options[optionsSize] = {
            title = attachmentType:gsub('^%l', string.upper),
            description = lib.locale('weapon_attachments.select_attachment'),
            onSelect = function()
                openAttachmentSelector(weapon.hash, attachmentType, values, currentValue)
            end,
        }
    end
    lib.registerContext({
        id = 'weapon_attachments',
        title = lib.locale('weapon_attachments.title', weapon.label),
        menu = 'weapon_shop',
        options = options,
    })
    lib.showContext('weapon_attachments')
end

openAttachmentSelector = function(weaponHash, attachmentType, values, currentValue)
    ---@type ContextOption[]
    local options = {
        {
            title = lib.locale('weapon_shop.go_back'),
            description = lib.locale('weapon_attachments.return_to_attachments'),
            onSelect = function()
                ---@type WeaponData|false
                local weapon = getWeaponByHash(weaponHash)
                if weapon then
                    openWeaponAttachments({
                        hash = weaponHash,
                        label = getWeaponLabel(weaponHash),
                    })
                end
            end,
        },
    }
    local optionsSize = 1
    local valuesCount = #values
    for i = 1, valuesCount do
        local value = values[i]
        local isSelected = value.value == currentValue
        local description

        if isSelected then
            description = lib.locale('weapon_attachments.currently_equipped')
        elseif value.owned then
            description = lib.locale('weapon_attachments.owned_equip')
        elseif value.price and value.price > 0 then
            description = lib.locale('weapon_shop.price', value.price)
        else
            description = lib.locale('weapon_attachments.click_to_equip')
        end

        optionsSize += 1
        options[optionsSize] = {
            title = value.label,
            description = description,
            onSelect = function()
                if value.price and value.price > 0 and not isSelected and not value.owned then
                    purchaseAttachment(weaponHash, attachmentType, value.value, value.price, value.label)
                else
                    updateWeaponAttachment(weaponHash, attachmentType, value.value)
                end
            end,
        }
    end
    lib.registerContext({
        id = 'attachment_selector',
        title = attachmentType:gsub('^%l', string.upper),
        menu = 'weapon_attachments',
        options = options,
    })
    lib.showContext('attachment_selector')
end

updateWeaponAttachment = function(weaponHash, attachmentType, attachmentHash)
    ---@type WeaponData|false
    local weaponData = getWeaponByHash(weaponHash)
    if not weaponData then return end
    weaponData.attachments[attachmentType] = attachmentHash
    lib.callback.trigger(lib.CALLBACK.UPDATE_WEAPON_ATTACHMENTS,
        function(
          success)
            if success then
                handleAttachmentUpdate(weaponHash)
                notify(lib.locale('weapon_attachments.notify_title'), lib.locale('weapon_attachments.updated'),
                    'success')
            end
        end, weaponHash, weaponData.attachments)
end

purchaseWeapon = function(hash)
    lib.callback.trigger(lib.CALLBACK.PURCHASE_WEAPON, function(success)
        if success then
            SetTimeout(100, function() openWeaponShop() end)
        else
            notify(lib.locale('weapon_shop.title'), lib.locale('weapon_shop.purchase_failed'), 'error')
        end
    end, hash)
end

purchaseAttachment = function(hash, attachmentType, attachmentHash, price, label)
    lib.callback.trigger(lib.CALLBACK.PURCHASE_ATTACHMENT, function(success)
        if success then
            notify(lib.locale('weapon_attachments.notify_title'),
                lib.locale('weapon_shop.purchased', label, price), 'success')
        end
    end, hash, attachmentType, attachmentHash)
end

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

-- TEMP: the weapon shop has no UI yet, so the keybind asks the server for an AP pistol, which it
-- only hands out where the shop can be used (FFA). Swap back to openWeaponShop once it does.
local function giveTempWeapon()
    if lib.isInputBlocked() then return end
    lib.emitServer(lib.SERVER_EVENT.TEMP_WEAPON_REQUESTED, {})
end
local _ = openWeaponShop

RegisterCommand('weaponshop', giveTempWeapon, false)
RegisterKeyMapping('weaponshop', lib.locale('keybinds.weaponshop'), 'keyboard', 'F6')

lib.onCache('weapon', function(weaponHash)
    if not weaponHash then return end

    if weaponHash ~= `WEAPON_UNARMED` and weaponHash ~= 0 then
        SetPedInfiniteAmmo(lib.cache.ped, true, weaponHash)
    end

    for hash, weapon in pairs(playerWeapons) do
        ---@type WeaponData
        local weaponData = weapon
        if joaat(hash) == weaponHash then
            applyWeaponAttachments(hash, weaponData.attachments)
            break
        end
    end
end)

local stealthKills = {
    `ACT_stealth_kill_a`,
    `ACT_stealth_kill_weapon`,
    `ACT_stealth_kill_b`,
    `ACT_stealth_kill_c`,
    `ACT_stealth_kill_d`,
    `ACT_stealth_kill_a_gardener`,
}
CreateThread(function()
    for i = 1, #stealthKills do
        local hash = stealthKills[i]
        RemoveStealthKill(hash, false)
    end
end)
