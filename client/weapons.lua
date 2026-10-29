local Config = require('shared.config')
local menu = require('client.ui.menu')
local nativehud = require('client.nativehud')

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
local function equipAttachment(weaponHash, attachmentType, hash)
    local weaponData = getWeaponByHash(weaponHash)
    if not weaponData then return end

    -- The local state follows WEAPON_ATTACHMENTS_UPDATED, so only the request gets the change.
    local attachments <const> = table.clone(weaponData.attachments or {})
    attachments[attachmentType] = hash
    lib.callback.trigger(lib.CALLBACK.UPDATE_WEAPON_ATTACHMENTS, function(success)
        nativehud.feed(lib.locale(success and 'weapon_attachments.updated' or 'weapon_attachments.update_failed'))
    end, weaponHash, attachments)
end

---@param weaponHash string
---@param attachmentType string
---@param choice AttachmentChoice
local function purchaseAttachment(weaponHash, attachmentType, choice)
    lib.callback.trigger(lib.CALLBACK.PURCHASE_ATTACHMENT, function(success)
        if success then
            nativehud.feed(lib.locale('weapon_shop.purchased', choice.label, choice.price))
        else
            nativehud.feed(lib.locale('weapon_attachments.purchase_failed'))
        end
    end, weaponHash, attachmentType, choice.hash)
end

---@param weapon { hash: string, label: string, price: integer }
local function purchaseWeapon(weapon)
    lib.callback.trigger(lib.CALLBACK.PURCHASE_WEAPON, function(success)
        if success then
            nativehud.feed(lib.locale('weapon_shop.purchased', weapon.label, weapon.price))
        else
            nativehud.feed(lib.locale('weapon_shop.purchase_failed'))
        end
    end, weapon.hash)
end

---@param price integer
---@return string
local function priceText(price)
    return price > 0 and lib.locale('weapon_shop.price', price) or lib.locale('weapon_shop.free')
end

--- One row per slot: Left/Right looks through its attachments, Enter equips the one shown or
--- buys it when it is not owned yet. Values are read live, a purchase shows once it lands.
---@param weaponHash string
---@param attachmentType string
---@param choices AttachmentChoice[] the empty slot first
---@return MenuRow
local function attachmentRow(weaponHash, attachmentType, choices)
    ---@return integer|string
    local function equipped()
        local weaponData = getWeaponByHash(weaponHash)
        return weaponData and weaponData.attachments and weaponData.attachments[attachmentType] or NONE
    end

    local shown = 1
    local current <const> = equipped()
    for i = 1, #choices do
        if choices[i].hash == current then shown = i end
    end

    return {
        label = lib.locale('weapon_attachments.types.' .. attachmentType),
        value = function()
            local choice = choices[shown]
            local weaponData = getWeaponByHash(weaponHash)
            local status
            if choice.hash == equipped() then
                status = lib.locale('weapon_attachments.equipped')
            elseif choice.hash == NONE then
                return choice.label
            elseif weaponData and ownsAttachment(weaponData, attachmentType, choice.hash) then
                status = lib.locale('weapon_shop.owned')
            else
                status = priceText(choice.price)
            end
            return lib.locale('weapon_attachments.value', choice.label, status)
        end,
        change = function(step)
            shown = (shown - 1 + step) % #choices + 1
        end,
        select = function()
            local choice = choices[shown]
            local weaponData = getWeaponByHash(weaponHash)
            if not weaponData or choice.hash == equipped() then return end

            if choice.hash == NONE or ownsAttachment(weaponData, attachmentType, choice.hash) then
                equipAttachment(weaponHash, attachmentType, choice.hash)
            else
                purchaseAttachment(weaponHash, attachmentType, choice)
            end
        end,
    }
end

---@param weapon { hash: string, label: string }
local function openAttachments(weapon)
    local groups = getWeaponAttachments(weapon.hash)
    local types = {}
    for attachmentType in pairs(groups) do
        types[#types + 1] = attachmentType
    end
    table.sort(types)

    local rows = {}
    for i = 1, #types do
        local attachmentType = types[i]
        local choices = { { label = lib.locale('weapon_attachments.none'), hash = NONE, price = 0 } }
        for _, attachment in ipairs(groups[attachmentType]) do
            choices[#choices + 1] = { label = attachment.label, hash = attachment.hash, price = attachment.price }
        end
        rows[i] = attachmentRow(weapon.hash, attachmentType, choices)
    end
    rows[#rows + 1] = { label = lib.locale('weapon_shop.back'), select = menu.back }

    menu.open({ title = lib.locale('weapon_attachments.title', weapon.label), rows = rows })
end

local shopOpen = false

--- One row per weapon: Enter buys it, or once owned opens its attachments.
local function openShop()
    local rows = {}
    for i = 1, #Config.WeaponShop.weapons do
        local weapon = Config.WeaponShop.weapons[i]
        local hasAttachments = next(getWeaponAttachments(weapon.hash)) ~= nil
        rows[i] = {
            label = weapon.label,
            value = function()
                return playerWeapons[weapon.hash] and lib.locale('weapon_shop.owned') or priceText(weapon.price)
            end,
            select = function()
                if not playerWeapons[weapon.hash] then
                    purchaseWeapon(weapon)
                elseif hasAttachments then
                    openAttachments(weapon)
                end
            end,
        }
    end
    rows[#rows + 1] = { label = lib.locale('weapon_shop.close'), select = menu.close }

    shopOpen = true
    menu.open({
        title = lib.locale('weapon_shop.title'),
        rows = rows,
        onClose = function() shopOpen = false end,
    })
end

--- The shop belongs to the modes that spend its wallet (FFA), like on the server.
---@return boolean
local function inFFA()
    return lib.cache.game?.group == 'ffa'
end

--- F6 opens the weapon shop, pressing it again closes it.
local function toggleMenu()
    if menu.isOpen() then
        menu.close()
    elseif inFFA() then
        openShop()
    else
        nativehud.feed(lib.locale('weapon_shop.ffa_only'))
    end
end

lib.onCache('game', function()
    if shopOpen and not inFFA() then
        menu.close()
    end
end)

lib.addKeybind({
    name = 'weaponshop',
    description = lib.locale('keybinds.weaponshop'),
    defaultKey = 'F6',
    onPressed = toggleMenu,
})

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
