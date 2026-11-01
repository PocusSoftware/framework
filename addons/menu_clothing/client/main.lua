--- The clothing menus over lib.clothing: F7 in the lobby edits and saves the appearance,
--- `outfitmenu` in F8 edits without saving (for building gamemode outfits with `outfitdump`).
--- Shown by the UI pack's menu, Left/Right changes a row (Shift: 10 at a time).

local ui = lib.ui

local FAST_STEP <const> = 10

---@param slot ClothingSlot
---@return MenuRow
local function menuRow(slot)
    return {
        label = slot.label,
        value = function()
            local value, _, max = slot.read()
            return slot.format(value, max)
        end,
        change = function(steps)
            lib.clothing.change(slot, steps)
        end,
        fastStep = FAST_STEP,
    }
end

---@class ClothingMenuOptions
---@field onSave fun()? adds a Save row
---@field onClose fun()?

---@param options ClothingMenuOptions?
local function open(options)
    if ui.isMenuOpen() then return end
    options = options or {}

    local rows = {}
    for i, slot in ipairs(lib.clothing.slots) do
        rows[i] = menuRow(slot)
    end
    if options.onSave then
        rows[#rows + 1] = { label = lib.locale('clothing_menu.save'), select = options.onSave }
    end
    rows[#rows + 1] = { label = lib.locale('clothing_menu.dump'), select = function() ExecuteCommand('outfitdump') end }
    rows[#rows + 1] = { label = lib.locale('clothing_menu.close'), select = function() ui.closeMenu() end }

    ui.openMenu({
        title = lib.locale(options.onSave and 'clothing_menu.title' or 'clothing_menu.title_unsaved'),
        rows = rows,
        onClose = options.onClose,
    })

    -- Without a UI pack nothing opened, whoever opened it must not wait for a close.
    if not ui.isMenuOpen() and options.onClose then
        options.onClose()
    end
end

RegisterCommand('clothing', function()
    if not lib.clothing.canEdit() or lib.isInputBlocked() or ui.isMenuOpen() then return end
    lib.clothing.startEditing()
    open({ onSave = lib.clothing.save, onClose = lib.clothing.stopEditing })
end, false)

RegisterCommand('outfitmenu', function()
    open()
end, false)

RegisterKeyMapping('clothing', lib.locale('keybinds.clothing'), 'keyboard', 'F7')
