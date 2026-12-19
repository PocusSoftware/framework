local ui = lib.ui
local function label(key)
    return lib.locale('friends.' .. key)
end

local function action(name, id)
    return function()
        ui.closeMenu()
        ExecuteCommand('friend' .. name .. ' ' .. id)
    end
end

---@param player FriendRow
local function playerRow(player)
    local id, status = player.id, player.status
    local title = ('#%d %s'):format(id, player.name or '')
    local row = { label = title }
    if status == 'available' then
        row.select = action('add', id)
    elseif status == 'pending' then
        row.value = function() return label('waiting') end
    else
        local incoming = status == 'incoming'
        row.value = function()
            return label(incoming and 'request' or player.name and 'online' or 'offline')
        end
        row.select = function()
            ---@type MenuRow[]
            local choices = {}
            for _, name in ipairs(incoming and { 'accept', 'decline' } or { 'remove' }) do
                choices[#choices + 1] = { label = label(name), select = action(name, id) }
            end
            ui.openMenu({ title = title, rows = choices })
        end
    end
    return row
end

RegisterCommand('friends', function()
    if ui.isMenuOpen() then return ui.closeMenu() end
    CreateThread(function()
        ---@type FriendRow[]?
        local players = lib.callback.await(lib.CALLBACK.GET_FRIENDS)
        if not players or ui.isMenuOpen() then return end
        ---@type MenuRow[], MenuRow[]
        local rows, available = {}, {}
        for _, status in ipairs({ 'incoming', 'friend', 'pending', 'available' }) do
            for _, player in ipairs(players) do
                if player.status == status then
                    local list = status == 'available' and available or rows
                    list[#list + 1] = playerRow(player)
                end
            end
        end
        rows[#rows + 1] = {
            label = label(#available > 0 and 'add' or 'empty'),
            select = function()
                if #available > 0 then ui.openMenu({ title = label('add'), rows = available }) end
            end,
        }
        ui.openMenu({ title = label('title'), rows = rows })
    end)
end, false)

RegisterKeyMapping('friends', label('title'), 'keyboard', '')
