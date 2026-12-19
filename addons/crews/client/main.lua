lib.onClient(lib.CLIENT_EVENT.CREW_UPDATED, function(payload)
    ---@cast payload ClientPayload.CrewUpdated
    lib.cache.set('crew', payload.crew)
end)

CreateThread(function()
    lib.cache.set('crew', lib.callback.await(lib.CALLBACK.GET_MY_CREW))
end)

local ui = lib.ui
local function label(key, ...)
    return lib.locale('crew.' .. key, ...)
end

local function command(text)
    return function()
        ui.closeMenu()
        ExecuteCommand('faction' .. text)
    end
end

local function prompt(action, suffix)
    return function()
        ui.closeMenu()
        CreateThread(function()
            AddTextEntry('POCUS_FACTION', label(action .. '_prompt'))
            DisplayOnscreenKeyboard(1, 'POCUS_FACTION', '', '', '', '', '', 21)
            while UpdateOnscreenKeyboard() == 0 do Wait(0) end
            local input = GetOnscreenKeyboardResult()
            if not input then return end
            if not input:match(action == 'invite' and '^%d+$' or '^%w+$') then
                return lib.notify({ title = label(action .. '_prompt'), type = 'error' })
            end
            command(action .. ' ' .. input .. (suffix or ''))()
        end)
    end
end

local function confirm(title, action)
    return function()
        ui.openMenu({ title = title, rows = {
            { label = label('cancel'), select = ui.menuBack },
            { label = label('confirm'), select = command(action) },
        } })
    end
end

---@class FactionMenu
---@field limit integer
---@field public public {name: string, count: integer}[]
---@field invite? string
---@field name? string
---@field leader? boolean
---@field members? { id: integer, name?: string, leader: boolean }[]
---@field fight? { count: integer, size: integer, ready: boolean, challenger?: string }

---@param data FactionMenu
local function buildMenu(data)
    ---@type MenuRow[]
    local rows = {}
    ---@param text string
    ---@param select fun()
    ---@param value string?
    local function add(text, select, value)
        rows[#rows + 1] = { label = text, select = select, value = value and function() return value end }
    end
    if not data.name then
        if data.invite then
            add(label('accept', data.invite), command('acceptinvite ' .. data.invite))
            add(label('decline'), command('declineinvite ' .. data.invite))
        end
        add(label('create_public'), prompt('create', ' public'))
        add(label('create_private'), prompt('create', ' private'))
        for _, entry in ipairs(data.public) do
            add(label('join', entry.name), command('join ' .. entry.name), ('%d/%d'):format(entry.count, data.limit))
        end
    else
        ---@type MenuRow[]
        local members = {}
        for _, member in ipairs(data.members) do
            local title = ('#%d %s'):format(member.id, member.name or label('offline'))
            local kick = data.leader and not member.leader and member.name
            members[#members + 1] = {
                label = title,
                value = function() return member.leader and label('leader') or kick and label('kick') or '' end,
                select = kick and confirm(label('remove', member.id), 'kick ' .. member.id) or nil,
            }
        end
        add(label('roster'), function()
            ui.openMenu({ title = data.name, rows = members })
        end, ('%d/%d'):format(#members, data.limit))
        if data.leader then add(label('invite'), prompt('invite')) end
        local fight = data.fight
        if fight then
            local count = label('ready_count', fight.count, fight.size)
            if data.leader then
                if fight.challenger then
                    add(label('fight', fight.challenger), command('acceptchallenge ' .. fight.challenger), count)
                    add(label('decline_fight'), command('declinechallenge ' .. fight.challenger))
                else
                    add(label('challenge'), prompt('challenge'), count)
                end
            else
                add(label(fight.ready and 'withdraw' or 'volunteer'), command('ready'), count)
            end
        end
        add(label('leave'), confirm(label('leave'), 'leave'))
    end
    return { title = data.name or label('title'), rows = rows }
end

RegisterCommand('faction', function()
    if ui.isMenuOpen() then return ui.closeMenu() end
    CreateThread(function()
        local data = lib.callback.await(lib.CALLBACK.GET_FACTION_MENU)
        if data and not ui.isMenuOpen() then ui.openMenu(buildMenu(data)) end
    end)
end, false)

RegisterKeyMapping('faction', label('title'), 'keyboard', '')
