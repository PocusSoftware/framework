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
            core.clothing.change(slot, steps)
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

    ---@type MenuRow[]
    local rows = {}
    for i, slot in ipairs(core.clothing.slots) do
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

    if not ui.isMenuOpen() and options.onClose then
        options.onClose()
    end
end

RegisterCommand('clothing', function()
    if not core.clothing.canEdit() or lib.isInputBlocked() or ui.isMenuOpen() then return end
    core.clothing.startEditing()
    open({ onSave = core.clothing.save, onClose = core.clothing.stopEditing })
end, false)

RegisterCommand('outfitmenu', function()
    open()
end, false)

RegisterKeyMapping('clothing', lib.locale('keybinds.clothing'), 'keyboard', 'F7')
