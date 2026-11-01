--- The settings menu (F3): every setting in lib.settings as a row, Left/Right or Enter changes
--- it. Only presentation, the settings themselves work without this addon.

local ui = lib.ui

---@param setting SettingListing
---@return string
local function valueOf(setting)
    local value = setting.get()
    if setting.kind == 'toggle' then
        return lib.locale(value and 'settings.on' or 'settings.off')
    end
    return setting.choices[value] or ''
end

---@return MenuOptions
local function buildMenu()
    local rows = {}
    for _, setting in ipairs(lib.settings.list()) do
        local key = setting.key
        rows[#rows + 1] = {
            label = setting.label,
            value = function() return valueOf(setting) end,
            change = function(step) lib.settings.step(key, step) end,
            select = setting.kind == 'toggle' and function() lib.settings.step(key) end or nil,
        }
    end
    rows[#rows + 1] = { label = lib.locale('settings.close'), select = function() ui.closeMenu() end }

    return { title = lib.locale('settings.title'), rows = rows }
end

--- F3 opens the settings, pressing it again closes them.
local function toggleMenu()
    if ui.isMenuOpen() then
        ui.closeMenu()
    else
        ui.openMenu(buildMenu())
    end
end

lib.addKeybind({
    name = 'open_settings',
    description = lib.locale('keybinds.open_settings'),
    defaultKey = 'F3',
    onPressed = toggleMenu,
})
