local ui = lib.ui
local settingsOpen = false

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
    ---@type MenuRow[]
    local rows = {}
    for _, setting in ipairs(core.settings.list()) do
        local key = setting.key
        rows[#rows + 1] = {
            label = setting.label,
            value = function() return valueOf(setting) end,
            change = function(step) core.settings.step(key, step) end,
            select = setting.kind == 'toggle' and function() core.settings.step(key) end or nil,
        }
    end
    rows[#rows + 1] = { label = lib.locale('settings.close'), select = function() ui.closeMenu() end }

    return {
        title = lib.locale('settings.title'),
        rows = rows,
        onClose = function() settingsOpen = false end,
    }
end

local function menuAllowed()
    return core.gamemode.option('settings') ~= false
end

lib.onCache('game', function(game, previous)
    if settingsOpen and (not menuAllowed() or game?.mode ~= previous?.mode) then
        ui.closeMenu()
    end
end)

local function toggleMenu()
    if not menuAllowed() then return end
    if ui.isMenuOpen() then
        ui.closeMenu()
    else
        settingsOpen = true
        ui.openMenu(buildMenu())
    end
end

lib.addKeybind({
    name = 'open_settings',
    description = lib.locale('keybinds.open_settings'),
    defaultKey = 'F3',
    onPressed = toggleMenu,
})
