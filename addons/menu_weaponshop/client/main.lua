
local ui = lib.ui
local shop = core.weaponshop

local NONE <const> = shop.NONE

---@param price integer
---@return string
local function priceText(price)
    return price > 0 and lib.locale('weapon_shop.price', price) or lib.locale('weapon_shop.free')
end

---@param weaponHash string
---@param attachmentType string
---@param choices AttachmentChoice[]
---@return MenuRow
local function attachmentRow(weaponHash, attachmentType, choices)
    ---@return integer|string
    local function equipped()
        local weaponData = shop.owned(weaponHash)
        return weaponData and weaponData.attachments and weaponData.attachments[attachmentType] or NONE
    end

    local label = lib.locale('weapon_attachments.types.' .. attachmentType)

    ---@param choice AttachmentChoice
    local function selectChoice(choice)
        local weaponData = shop.owned(weaponHash)
        if not weaponData or choice.hash == equipped() then return end

        if choice.hash == NONE or shop.ownsAttachment(weaponData, attachmentType, choice.hash) then
            shop.equipAttachment(weaponHash, attachmentType, choice.hash, function(success)
                ui.feed(lib.locale(success and 'weapon_attachments.updated' or 'weapon_attachments.update_failed'))
            end)
        else
            shop.purchaseAttachment(weaponHash, attachmentType, choice.hash, function(success)
                ui.feed(success and lib.locale('weapon_shop.purchased', choice.label, choice.price)
                    or lib.locale('weapon_attachments.purchase_failed'))
            end)
        end
    end

    local function openChoices()
        ---@type MenuRow[]
        local rows = {}
        for i = 1, #choices do
            local choice = choices[i]
            rows[i] = {
                label = choice.label,
                value = function()
                    if choice.hash == equipped() then return lib.locale('weapon_attachments.equipped') end
                    if choice.hash == NONE then return '' end
                    local data = shop.owned(weaponHash)
                    if data and shop.ownsAttachment(data, attachmentType, choice.hash) then
                        return lib.locale('weapon_shop.owned')
                    end
                    return priceText(choice.price)
                end,
                select = function() selectChoice(choice) end,
            }
        end
        rows[#rows + 1] = { label = lib.locale('weapon_shop.back'), select = ui.menuBack }
        ui.openMenu({ title = label, rows = rows })
    end

    return {
        label = label,
        value = function()
            local current = equipped()
            for i = 1, #choices do
                if choices[i].hash == current then return choices[i].label .. '  >' end
            end
            return lib.locale('weapon_attachments.none') .. '  >'
        end,
        select = openChoices,
    }
end

---@param weapon { hash: string, label: string }
local function openAttachments(weapon)
    local groups = shop.attachmentsOf(weapon.hash)
    ---@type string[]
    local types = {}
    for attachmentType in pairs(groups) do
        types[#types + 1] = attachmentType
    end
    table.sort(types)

    ---@type MenuRow[]
    local rows = {}
    for i = 1, #types do
        local attachmentType = types[i]
        ---@type AttachmentChoice[]
        local choices = {}
        for _, attachment in ipairs(groups[attachmentType]) do
            choices[#choices + 1] = { label = attachment.label, hash = attachment.hash, price = attachment.price }
        end
        choices[#choices + 1] = { label = lib.locale('weapon_attachments.none'), hash = NONE, price = 0 }
        rows[i] = attachmentRow(weapon.hash, attachmentType, choices)
    end
    rows[#rows + 1] = { label = lib.locale('weapon_shop.back'), select = ui.menuBack }

    ui.openMenu({ title = lib.locale('weapon_attachments.title', weapon.label), rows = rows })
end

local shopOpen = false

local function openShop()
    ---@type MenuRow[]
    local rows = {}
    local weapons = shop.weapons()
    for i = 1, #weapons do
        local weapon = weapons[i]
        local hasAttachments = next(shop.attachmentsOf(weapon.hash)) ~= nil
        rows[i] = {
            label = weapon.label,
            value = function()
                return shop.owned(weapon.hash) and lib.locale('weapon_shop.owned') or priceText(weapon.price)
            end,
            select = function()
                if not shop.owned(weapon.hash) then
                    shop.purchaseWeapon(weapon.hash, function(success)
                        ui.feed(success and lib.locale('weapon_shop.purchased', weapon.label, weapon.price)
                            or lib.locale('weapon_shop.purchase_failed'))
                    end)
                elseif hasAttachments then
                    openAttachments(weapon)
                end
            end,
        }
    end
    rows[#rows + 1] = { label = lib.locale('weapon_shop.close'), select = ui.closeMenu }

    shopOpen = true
    ui.openMenu({
        title = lib.locale('weapon_shop.title'),
        rows = rows,
        onClose = function() shopOpen = false end,
    })
end

local function toggleMenu()
    if ui.isMenuOpen() then
        ui.closeMenu()
    elseif shop.isAvailable() then
        openShop()
    else
        ui.feed(lib.locale('weapon_shop.unavailable'))
    end
end

lib.onCache('game', function()
    if shopOpen and not shop.isAvailable() then
        ui.closeMenu()
    end
end)

lib.addKeybind({
    name = 'weaponshop',
    description = lib.locale('keybinds.weaponshop'),
    defaultKey = 'F6',
    onPressed = toggleMenu,
})
