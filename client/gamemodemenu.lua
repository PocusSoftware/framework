local menu = require('client.ui.menu')

--- Builds the menu from the server's current list: every mode with how many play or queue
--- for it, Enter joins one. Leave only shows while in a mode.
---@param data { modes: GameModeListing[], current: string? }
---@return MenuOptions
local function buildMenu(data)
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
                menu.close()
                if mode.id ~= data.current then
                    lib.emitServer(lib.SERVER_EVENT.GAMEMODE_PICKED, { id = mode.id })
                end
            end,
        }
    end

    if data.current then
        rows[#rows + 1] = {
            label = lib.locale('gamemode_menu.leave'),
            select = function()
                menu.close()
                lib.emitServer(lib.SERVER_EVENT.GAMEMODE_LEFT, {})
            end,
        }
    end

    rows[#rows + 1] = { label = lib.locale('gamemode_menu.close'), select = menu.close }
    return { title = lib.locale('gamemode_menu.title'), rows = rows }
end

--- F5 opens the gamemodes, pressing it again closes them.
local function toggleMenu()
    if menu.isOpen() then
        menu.close()
        return
    end

    CreateThread(function()
        local data = lib.callback.await(lib.CALLBACK.GET_GAMEMODES)
        if data and not menu.isOpen() then
            menu.open(buildMenu(data))
        end
    end)
end

lib.addKeybind({
    name = 'open_gamemodes',
    description = lib.locale('keybinds.open_gamemodes'),
    defaultKey = 'F5',
    onPressed = toggleMenu,
})
