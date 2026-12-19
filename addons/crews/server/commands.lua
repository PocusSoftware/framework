local config = require('addons.crews.config.server')
local store = require('addons.crews.server.store')
local db = core.db

local MAX_MEMBERS <const> = config.Crews.maxMembers

local crews, crewOfPid, pendingInvites = store.crews, store.crewOfPid, store.pendingInvites
local saveCrew, deleteCrew, findCrewByName, isValidName = store.saveCrew, store.deleteCrew, store.findCrewByName, store.isValidName
local pushCrewToPid, pushCrewToMembers = store.pushCrewToPid, store.pushCrewToMembers

lib.callback.register(lib.CALLBACK.GET_MY_CREW, function(source)
    local pid = db.getPermanentId(source)
    local crew = pid and crews[crewOfPid[pid]]
    if not crew then
        return nil
    end

    return { name = crew.name, public = crew.public, members = crew.members }
end)

lib.addCommand({ 'factioncreate', 'crewcreate' }, {
    help = lib.locale('commands.crewcreate.help'),
    params = {
        { name = 'name', type = 'string', help = lib.locale('commands.crewcreate.name_help') },
        { name = 'visibility', type = 'string', help = lib.locale('commands.crewcreate.visibility_help') },
    },
}, function(source, args)
    local pid = db.getPermanentId(source)
    if not pid then return end

    if crewOfPid[pid] then
        lib.notify(source, { title = lib.locale('crew.already_in_crew_title'), description = lib.locale('crew.already_in_crew'), type = 'error' })
        return
    end

    if not isValidName(args.name) then
        lib.notify(source, { title = lib.locale('crew.invalid_name_title'), description = lib.locale('crew.invalid_name'), type = 'error' })
        return
    end

    if findCrewByName(args.name) then
        lib.notify(source, { title = lib.locale('crew.name_taken_title'), description = lib.locale('crew.name_taken'), type = 'error' })
        return
    end

    local visibility = args.visibility and args.visibility:lower() or nil
    if visibility ~= 'public' and visibility ~= 'private' then
        lib.notify(source, { title = lib.locale('crew.invalid_visibility_title'), description = lib.locale('crew.invalid_visibility'), type = 'error' })
        return
    end

    ---@type Crew
    local crew = {
        id = store.nextId(),
        name = args.name,
        owner = pid,
        members = { pid },
        public = visibility == 'public',
    }

    crews[crew.id] = crew
    pendingInvites[pid] = nil
    crewOfPid[pid] = crew.id
    saveCrew(crew)
    pushCrewToMembers(crew)

    lib.notify(source, { title = lib.locale('crew.created_title'), description = lib.locale('crew.created', crew.name), type = 'success' })
end)

lib.addCommand({ 'factioninvite', 'crewinvite' }, {
    help = lib.locale('commands.crewinvite.help'),
    params = {
        { name = 'target', type = 'playerId', help = lib.locale('commands.crewinvite.target_help') },
    },
}, function(source, args)
    local pid = db.getPermanentId(source)
    local crew = pid and crews[crewOfPid[pid]]
    if not crew then
        lib.notify(source, { title = lib.locale('crew.not_in_crew_title'), description = lib.locale('crew.not_in_crew'), type = 'error' })
        return
    end

    if crew.owner ~= pid then
        lib.notify(source, { title = lib.locale('crew.not_owner_title'), description = lib.locale('crew.not_owner'), type = 'error' })
        return
    end

    if #crew.members >= MAX_MEMBERS then
        lib.notify(source, { title = lib.locale('crew.crew_full_title'), description = lib.locale('crew.crew_full', MAX_MEMBERS), type = 'error' })
        return
    end

    local targetPid = db.getPermanentId(args.target)
    if not targetPid then return end

    if crewOfPid[targetPid] then
        lib.notify(source, { title = lib.locale('crew.target_in_crew_title'), description = lib.locale('crew.target_in_crew'), type = 'error' })
        return
    end

    if pendingInvites[targetPid] and crews[pendingInvites[targetPid].id] then
        return lib.notify(source, { title = lib.locale('crew.pending'), type = 'error' })
    end
    local invite = { id = crew.id }
    pendingInvites[targetPid] = invite
    SetTimeout(120000, function()
        if pendingInvites[targetPid] == invite then pendingInvites[targetPid] = nil end
    end)

    lib.notify(source, { title = lib.locale('crew.invited_title'), description = lib.locale('crew.invited', targetPid), type = 'success' })
    lib.notify(args.target, { title = lib.locale('crew.invite_received_title'), description = lib.locale('crew.invite_received', crew.name), type = 'info' })
end)

lib.addCommand({ 'factionacceptinvite', 'crewacceptinvite' }, {
    help = lib.locale('commands.crewacceptinvite.help'),
}, function(source, args)
    local pid = db.getPermanentId(source)
    if not pid then return end

    if crewOfPid[pid] then
        lib.notify(source, { title = lib.locale('crew.already_in_crew_title'), description = lib.locale('crew.already_in_crew'), type = 'error' })
        return
    end

    ---@type { id: integer }?
    local invite = pendingInvites[pid]
    local crew = invite and crews[invite.id]
    if not crew or (args[1] and args[1] ~= crew.name) then
        lib.notify(source, { title = lib.locale('crew.no_invite_title'), description = lib.locale('crew.no_invite'), type = 'error' })
        return
    end

    if #crew.members >= MAX_MEMBERS then
        lib.notify(source, { title = lib.locale('crew.crew_full_title'), description = lib.locale('crew.crew_full', MAX_MEMBERS), type = 'error' })
        return
    end

    crew.members[#crew.members + 1] = pid
    pendingInvites[pid] = nil
    crewOfPid[pid] = crew.id
    saveCrew(crew)
    pushCrewToMembers(crew)

    lib.notify(source, { title = lib.locale('crew.joined_title'), description = lib.locale('crew.joined', crew.name), type = 'success' })
end)

lib.addCommand({ 'factionjoin', 'crewjoin' }, {
    help = lib.locale('commands.crewjoin.help'),
    params = {
        { name = 'name', type = 'string', help = lib.locale('commands.crewjoin.name_help') },
    },
}, function(source, args)
    local pid = db.getPermanentId(source)
    if not pid then return end

    if crewOfPid[pid] then
        lib.notify(source, { title = lib.locale('crew.already_in_crew_title'), description = lib.locale('crew.already_in_crew'), type = 'error' })
        return
    end

    ---@type Crew?
    local crew = crews[findCrewByName(args.name)]
    if not crew then
        lib.notify(source, { title = lib.locale('crew.crew_not_found_title'), description = lib.locale('crew.crew_not_found'), type = 'error' })
        return
    end

    if not crew.public then
        lib.notify(source, { title = lib.locale('crew.crew_not_public_title'), description = lib.locale('crew.crew_not_public'), type = 'error' })
        return
    end

    if #crew.members >= MAX_MEMBERS then
        lib.notify(source, { title = lib.locale('crew.crew_full_title'), description = lib.locale('crew.crew_full', MAX_MEMBERS), type = 'error' })
        return
    end

    crew.members[#crew.members + 1] = pid
    pendingInvites[pid] = nil
    crewOfPid[pid] = crew.id
    saveCrew(crew)
    pushCrewToMembers(crew)

    lib.notify(source, { title = lib.locale('crew.joined_title'), description = lib.locale('crew.joined', crew.name), type = 'success' })
end)

lib.addCommand({ 'factionkick', 'crewkick' }, {
    help = lib.locale('commands.crewkick.help'),
    params = {
        { name = 'target', type = 'playerId', help = lib.locale('commands.crewkick.target_help') },
    },
}, function(source, args)
    local pid = db.getPermanentId(source)
    local crew = pid and crews[crewOfPid[pid]]
    if not crew then
        lib.notify(source, { title = lib.locale('crew.not_in_crew_title'), description = lib.locale('crew.not_in_crew'), type = 'error' })
        return
    end

    if crew.owner ~= pid then
        lib.notify(source, { title = lib.locale('crew.not_owner_title'), description = lib.locale('crew.not_owner'), type = 'error' })
        return
    end

    local targetPid = db.getPermanentId(args.target)
    if not targetPid then return end

    if targetPid == pid then
        lib.notify(source, { title = lib.locale('crew.cant_kick_self_title'), description = lib.locale('crew.cant_kick_self'), type = 'error' })
        return
    end

    if crewOfPid[targetPid] ~= crew.id then
        lib.notify(source, { title = lib.locale('crew.not_member_title'), description = lib.locale('crew.not_member'), type = 'error' })
        return
    end

    for i = 1, #crew.members do
        if crew.members[i] == targetPid then
            table.remove(crew.members, i)
            break
        end
    end

    crewOfPid[targetPid] = nil
    lib.hook.emit('crew:memberLeft', targetPid)
    saveCrew(crew)
    pushCrewToPid(targetPid, nil)
    pushCrewToMembers(crew)

    lib.notify(source, { title = lib.locale('crew.kicked_title'), description = lib.locale('crew.kicked', targetPid), type = 'success' })
    lib.notify(args.target, { title = lib.locale('crew.kicked_target_title'), description = lib.locale('crew.kicked_target', crew.name), type = 'error' })
end)

lib.addCommand({ 'factionleave', 'crewleave' }, {
    help = lib.locale('commands.crewleave.help'),
}, function(source)
    local pid = db.getPermanentId(source)
    local crew = pid and crews[crewOfPid[pid]]
    if not pid or not crew then
        lib.notify(source, { title = lib.locale('crew.not_in_crew_title'), description = lib.locale('crew.not_in_crew'), type = 'error' })
        return
    end

    for i = 1, #crew.members do
        if crew.members[i] == pid then
            table.remove(crew.members, i)
            break
        end
    end

    crewOfPid[pid] = nil
    lib.hook.emit('crew:memberLeft', pid)
    pushCrewToPid(pid, nil)
    lib.notify(source, { title = lib.locale('crew.left_title'), description = lib.locale('crew.left', crew.name), type = 'success' })

    if #crew.members == 0 then
        deleteCrew(crew)
        return
    end

    if crew.owner == pid then
        crew.owner = crew.members[1]
        local newOwnerSource = db.getSourceFromPermanentId(crew.owner)
        if newOwnerSource then
            lib.notify(newOwnerSource, { title = lib.locale('crew.promoted_title'), description = lib.locale('crew.promoted', crew.name), type = 'info' })
        end
    end

    saveCrew(crew)
    pushCrewToMembers(crew)
end)

lib.addCommand({ 'factioninfo', 'crewinfo' }, {
    help = lib.locale('commands.crewinfo.help'),
}, function(source)
    local pid = db.getPermanentId(source)
    local crew = pid and crews[crewOfPid[pid]]
    if not crew then
        lib.notify(source, { title = lib.locale('crew.not_in_crew_title'), description = lib.locale('crew.not_in_crew'), type = 'error' })
        return
    end

    lib.notify(source, {
        title = lib.locale('crew.info_title'),
        description = lib.locale('crew.info', crew.name, crew.public and 'public' or 'private', #crew.members, MAX_MEMBERS, crew.owner),
        type = 'info',
    })
end)

lib.addCommand({ 'factionlist', 'crewlist' }, {
    help = lib.locale('commands.crewlist.help'),
}, function(source)
    ---@type string[]
    local entries = {}
    local count = 0

    for _, crew in pairs(crews) do
        if crew.public then
            count = count + 1
            entries[count] = lib.locale('crew.list_entry', crew.name, #crew.members, MAX_MEMBERS)
        end
    end

    lib.notify(source, {
        title = lib.locale('crew.list_title'),
        description = #entries > 0 and table.concat(entries, '\n') or lib.locale('crew.list_empty'),
        type = 'info',
    })
end)

lib.addCommand('factiondeclineinvite', function(source, args)
    local pid = db.getPermanentId(source)
    if not pid then return end
    ---@type { id: integer }?
    local invite = pendingInvites[pid]
    local crew = invite and crews[invite.id]
    if crew and (not args[1] or args[1] == crew.name) then pendingInvites[pid] = nil end
end)

lib.callback.register(lib.CALLBACK.GET_FACTION_MENU, function(source)
    local pid = db.getPermanentId(source)
    if not pid then return nil end
    local crew = crews[crewOfPid[pid]]
    ---@type FactionMenu
    local data = { limit = MAX_MEMBERS, public = {} }
    if not crew then
        ---@type Crew?
        local invite = pendingInvites[pid] and crews[pendingInvites[pid].id]
        data.invite = invite and invite.name
        for _, entry in pairs(crews) do
            if entry.public and #entry.members < MAX_MEMBERS then
                table.insert(data.public, { name = entry.name, count = #entry.members })
            end
        end
        table.sort(data.public, function(a, b) return a.name < b.name end)
        return data
    end

    data.name = crew.name
    data.leader = crew.owner == pid
    data.members = {}
    for _, id in ipairs(crew.members) do
        local src = lib.resolvePlayerId(id)
        table.insert(data.members, { id = id, name = src and GetPlayerName(src) or nil, leader = id == crew.owner })
    end
    if core.crews.fightStatus then data.fight = core.crews.fightStatus(crew, source) end
    return data
end)
