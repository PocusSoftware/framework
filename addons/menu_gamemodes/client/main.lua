local ui = lib.ui

---@param data { modes: GameModeListing[], current: string? }
---@return MenuOptions
local function buildMenu(data)
    ---@type MenuRow[]
    local rows = {}
    for _, mode in ipairs(data.modes) do
        rows[#rows + 1] = {
            label = mode.label,
            value = function()
                if mode.id == data.current then
                    return lib.locale('gamemode_menu.current')
                end
                return lib.locale('gamemode_menu.players', mode.players, mode.maxPlayers)
            end,
            select = function()
                ui.closeMenu()
                if mode.id ~= data.current then
                    core.gamemode.pick(mode.id)
                end
            end,
        }
    end

    if data.current then
        rows[#rows + 1] = {
            label = lib.locale('gamemode_menu.leave'),
            select = function()
                ui.closeMenu()
                core.gamemode.leaveCurrent()
            end,
        }
    end

    rows[#rows + 1] = { label = lib.locale('gamemode_menu.close'), select = ui.closeMenu }
    return { title = lib.locale('gamemode_menu.title'), rows = rows }
end

local function toggleMenu()
    if ui.isMenuOpen() then
        ui.closeMenu()
        return
    end

    CreateThread(function()
        local data = core.gamemode.fetch()
        if data and not ui.isMenuOpen() then
            ui.openMenu(buildMenu(data))
        end
    end)
end

lib.addKeybind({
    name = 'open_gamemodes',
    description = lib.locale('keybinds.open_gamemodes'),
    defaultKey = 'F5',
    onPressed = toggleMenu,
})
