local functions = require('core.server.database.functions')
local modes = require('core.server.gamemodes.modes')
local games = require('core.server.gamemodes.games')
local config = require('core.server.config')

local SetResourceKvpNoSync = SetResourceKvpNoSync
local DeleteResourceKvpNoSync = DeleteResourceKvpNoSync
local FlushResourceKvp = FlushResourceKvp
local GetGameTimer = GetGameTimer
local json = json

local MAX_MEMBERS <const> = config.Crews.maxMembers
local FIGHT_SIZE <const> = config.Crews.fightSize
local CHALLENGE_TIMEOUT <const> = config.Crews.challengeTimeout * 1000

---@class Crew
---@field id integer
---@field name string
---@field owner integer permanent id
---@field members integer[] permanent ids, index 1 is the founder
---@field public boolean

---@type table<integer, Crew>
local crews = {}
---@type table<integer, integer> permanent id -> crew id
local crewOfPid = {}
---@type table<integer, integer> invited player's permanent id -> crew id
local pendingInvites = {}
---@type table<integer, { fromCrewId: integer, expires: integer }> target crew id -> challenge
local pendingChallenges = {}

local nextCrewId = 0

---@param crew Crew
local function saveCrew(crew)
    SetResourceKvpNoSync('crew:' .. crew.id, json.encode(crew))
    FlushResourceKvp()
end

---@param crew Crew
local function deleteCrew(crew)
    crews[crew.id] = nil
    pendingChallenges[crew.id] = nil
    DeleteResourceKvpNoSync('crew:' .. crew.id)
    FlushResourceKvp()
end

local function loadCrews()
    functions.iterateKvp('crew:', function(_, crew)
        crews[crew.id] = crew

        for i = 1, #crew.members do
            crewOfPid[crew.members[i]] = crew.id
        end

        if crew.id > nextCrewId then
            nextCrewId = crew.id
        end
    end)
end

---@param name string
---@return integer?
local function findCrewByName(name)
    for id, crew in pairs(crews) do
        if crew.name:lower() == name:lower() then
            return id
        end
    end
end

---@param name unknown
---@return boolean
local function isValidName(name)
    return type(name) == 'string' and #name >= 3 and #name <= 20 and name:match('^%w+$') ~= nil
end

---@param crew Crew?
---@return { name: string, public: boolean, members: integer[] }?
local function toClientCrew(crew)
    if not crew then return nil end
    return { name = crew.name, public = crew.public, members = crew.members }
end

---@param targetPid integer
---@param crew Crew?
local function pushCrewToPid(targetPid, crew)
    local src = functions.GetSourceFromPermanentId(targetPid)
    if src then
        lib.emitClient(src, lib.CLIENT_EVENT.CREW_UPDATED, { crew = toClientCrew(crew) })
    end
end

---@param crew Crew
local function pushCrewToMembers(crew)
    for i = 1, #crew.members do
        pushCrewToPid(crew.members[i], crew)
    end
end

---@param crew Crew
---@param count integer
---@return integer[]
local function onlineSources(crew, count)
    local sources = {}
    local size = 0

    for i = 1, #crew.members do
        if size >= count then
            break
        end

        local src = functions.GetSourceFromPermanentId(crew.members[i])
        if src then
            size += 1
            sources[size] = src
        end
    end

    return sources
end

lib.callback.register(lib.CALLBACK.GET_MY_CREW, function(source)
    local pid = functions.GetPermanentId(source)
    local crew = pid and crews[crewOfPid[pid]]
    if not crew then
        return nil
    end

    return { name = crew.name, public = crew.public, members = crew.members }
end)

lib.addCommand('crewcreate', {
    help = lib.locale('commands.crewcreate.help'),
    params = {
        { name = 'name', type = 'string', help = lib.locale('commands.crewcreate.name_help') },
        { name = 'visibility', type = 'string', help = lib.locale('commands.crewcreate.visibility_help') },
    },
}, function(source, args)
    local pid = functions.GetPermanentId(source)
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

    nextCrewId += 1

    ---@type Crew
    local crew = {
        id = nextCrewId,
        name = args.name,
        owner = pid,
        members = { pid },
        public = visibility == 'public',
    }

    crews[crew.id] = crew
    crewOfPid[pid] = crew.id
    saveCrew(crew)
    pushCrewToMembers(crew)

    lib.notify(source, { title = lib.locale('crew.created_title'), description = lib.locale('crew.created', crew.name), type = 'success' })
end)

lib.addCommand('crewinvite', {
    help = lib.locale('commands.crewinvite.help'),
    params = {
        { name = 'target', type = 'playerId', help = lib.locale('commands.crewinvite.target_help') },
    },
}, function(source, args)
    local pid = functions.GetPermanentId(source)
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

    local targetPid = functions.GetPermanentId(args.target)
    if not targetPid then return end

    if crewOfPid[targetPid] then
        lib.notify(source, { title = lib.locale('crew.target_in_crew_title'), description = lib.locale('crew.target_in_crew'), type = 'error' })
        return
    end

    pendingInvites[targetPid] = crew.id

    lib.notify(source, { title = lib.locale('crew.invited_title'), description = lib.locale('crew.invited', args.target), type = 'success' })
    lib.notify(args.target, { title = lib.locale('crew.invite_received_title'), description = lib.locale('crew.invite_received', crew.name), type = 'info' })
end)

lib.addCommand('crewacceptinvite', {
    help = lib.locale('commands.crewacceptinvite.help'),
}, function(source)
    local pid = functions.GetPermanentId(source)
    if not pid then return end

    if crewOfPid[pid] then
        lib.notify(source, { title = lib.locale('crew.already_in_crew_title'), description = lib.locale('crew.already_in_crew'), type = 'error' })
        return
    end

    local crewId = pendingInvites[pid]
    local crew = crewId and crews[crewId]
    if not crew then
        lib.notify(source, { title = lib.locale('crew.no_invite_title'), description = lib.locale('crew.no_invite'), type = 'error' })
        return
    end

    pendingInvites[pid] = nil

    if #crew.members >= MAX_MEMBERS then
        lib.notify(source, { title = lib.locale('crew.crew_full_title'), description = lib.locale('crew.crew_full', MAX_MEMBERS), type = 'error' })
        return
    end

    crew.members[#crew.members + 1] = pid
    crewOfPid[pid] = crew.id
    saveCrew(crew)
    pushCrewToMembers(crew)

    lib.notify(source, { title = lib.locale('crew.joined_title'), description = lib.locale('crew.joined', crew.name), type = 'success' })
end)

lib.addCommand('crewjoin', {
    help = lib.locale('commands.crewjoin.help'),
    params = {
        { name = 'name', type = 'string', help = lib.locale('commands.crewjoin.name_help') },
    },
}, function(source, args)
    local pid = functions.GetPermanentId(source)
    if not pid then return end

    if crewOfPid[pid] then
        lib.notify(source, { title = lib.locale('crew.already_in_crew_title'), description = lib.locale('crew.already_in_crew'), type = 'error' })
        return
    end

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
    crewOfPid[pid] = crew.id
    saveCrew(crew)
    pushCrewToMembers(crew)

    lib.notify(source, { title = lib.locale('crew.joined_title'), description = lib.locale('crew.joined', crew.name), type = 'success' })
end)

lib.addCommand('crewkick', {
    help = lib.locale('commands.crewkick.help'),
    params = {
        { name = 'target', type = 'playerId', help = lib.locale('commands.crewkick.target_help') },
    },
}, function(source, args)
    local pid = functions.GetPermanentId(source)
    local crew = pid and crews[crewOfPid[pid]]
    if not crew then
        lib.notify(source, { title = lib.locale('crew.not_in_crew_title'), description = lib.locale('crew.not_in_crew'), type = 'error' })
        return
    end

    if crew.owner ~= pid then
        lib.notify(source, { title = lib.locale('crew.not_owner_title'), description = lib.locale('crew.not_owner'), type = 'error' })
        return
    end

    local targetPid = functions.GetPermanentId(args.target)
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
    saveCrew(crew)
    pushCrewToPid(targetPid, nil)
    pushCrewToMembers(crew)

    lib.notify(source, { title = lib.locale('crew.kicked_title'), description = lib.locale('crew.kicked', args.target), type = 'success' })
    lib.notify(args.target, { title = lib.locale('crew.kicked_target_title'), description = lib.locale('crew.kicked_target', crew.name), type = 'error' })
end)

lib.addCommand('crewleave', {
    help = lib.locale('commands.crewleave.help'),
}, function(source)
    local pid = functions.GetPermanentId(source)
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
    pushCrewToPid(pid, nil)
    lib.notify(source, { title = lib.locale('crew.left_title'), description = lib.locale('crew.left', crew.name), type = 'success' })

    if #crew.members == 0 then
        deleteCrew(crew)
        return
    end

    if crew.owner == pid then
        crew.owner = crew.members[1]
        local newOwnerSource = functions.GetSourceFromPermanentId(crew.owner)
        if newOwnerSource then
            lib.notify(newOwnerSource, { title = lib.locale('crew.promoted_title'), description = lib.locale('crew.promoted', crew.name), type = 'info' })
        end
    end

    saveCrew(crew)
    pushCrewToMembers(crew)
end)

lib.addCommand('crewinfo', {
    help = lib.locale('commands.crewinfo.help'),
}, function(source)
    local pid = functions.GetPermanentId(source)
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

lib.addCommand('crewlist', {
    help = lib.locale('commands.crewlist.help'),
}, function(source)
    local entries = {}
    local count = 0

    for _, crew in pairs(crews) do
        if crew.public then
            count += 1
            entries[count] = lib.locale('crew.list_entry', crew.name, #crew.members, MAX_MEMBERS)
        end
    end

    lib.notify(source, {
        title = lib.locale('crew.list_title'),
        description = #entries > 0 and table.concat(entries, '\n') or lib.locale('crew.list_empty'),
        type = 'info',
    })
end)

lib.addCommand('crewchallenge', {
    help = lib.locale('commands.crewchallenge.help'),
    params = {
        { name = 'name', type = 'string', help = lib.locale('commands.crewchallenge.name_help') },
    },
}, function(source, args)
    local pid = functions.GetPermanentId(source)
    local crew = pid and crews[crewOfPid[pid]]
    if not crew then
        lib.notify(source, { title = lib.locale('crew.not_in_crew_title'), description = lib.locale('crew.not_in_crew'), type = 'error' })
        return
    end

    if crew.owner ~= pid then
        lib.notify(source, { title = lib.locale('crew.not_owner_title'), description = lib.locale('crew.not_owner'), type = 'error' })
        return
    end

    if #crew.members < FIGHT_SIZE then
        lib.notify(source, { title = lib.locale('crew.not_enough_members_title'), description = lib.locale('crew.not_enough_members', FIGHT_SIZE), type = 'error' })
        return
    end

    local target = crews[findCrewByName(args.name)]
    if not target then
        lib.notify(source, { title = lib.locale('crew.crew_not_found_title'), description = lib.locale('crew.crew_not_found'), type = 'error' })
        return
    end

    if target.id == crew.id then
        lib.notify(source, { title = lib.locale('crew.same_crew_title'), description = lib.locale('crew.same_crew'), type = 'error' })
        return
    end

    if #target.members < FIGHT_SIZE then
        lib.notify(source, { title = lib.locale('crew.not_enough_members_title'), description = lib.locale('crew.target_not_enough_members', FIGHT_SIZE), type = 'error' })
        return
    end

    pendingChallenges[target.id] = { fromCrewId = crew.id, expires = GetGameTimer() + CHALLENGE_TIMEOUT }

    lib.notify(source, { title = lib.locale('crew.challenge_sent_title'), description = lib.locale('crew.challenge_sent', target.name), type = 'success' })

    local targetOwnerSource = functions.GetSourceFromPermanentId(target.owner)
    if targetOwnerSource then
        lib.notify(targetOwnerSource, { title = lib.locale('crew.challenge_received_title'), description = lib.locale('crew.challenge_received', crew.name), type = 'info' })
    end
end)

lib.addCommand('crewacceptchallenge', {
    help = lib.locale('commands.crewacceptchallenge.help'),
}, function(source)
    local pid = functions.GetPermanentId(source)
    local crew = pid and crews[crewOfPid[pid]]
    if not crew then
        lib.notify(source, { title = lib.locale('crew.not_in_crew_title'), description = lib.locale('crew.not_in_crew'), type = 'error' })
        return
    end

    if crew.owner ~= pid then
        lib.notify(source, { title = lib.locale('crew.not_owner_title'), description = lib.locale('crew.not_owner'), type = 'error' })
        return
    end

    local challenge = pendingChallenges[crew.id]
    if not challenge then
        lib.notify(source, { title = lib.locale('crew.no_challenge_title'), description = lib.locale('crew.no_challenge'), type = 'error' })
        return
    end

    pendingChallenges[crew.id] = nil

    if GetGameTimer() > challenge.expires then
        lib.notify(source, { title = lib.locale('crew.challenge_expired_title'), description = lib.locale('crew.challenge_expired'), type = 'error' })
        return
    end

    local challenger = crews[challenge.fromCrewId]
    if not challenger or #challenger.members < FIGHT_SIZE or #crew.members < FIGHT_SIZE then
        lib.notify(source, { title = lib.locale('crew.not_enough_members_title'), description = lib.locale('crew.not_enough_members', FIGHT_SIZE), type = 'error' })
        return
    end

    local sourcesA = onlineSources(challenger, FIGHT_SIZE)
    local sourcesB = onlineSources(crew, FIGHT_SIZE)
    if #sourcesA < FIGHT_SIZE or #sourcesB < FIGHT_SIZE then
        lib.notify(source, { title = lib.locale('crew.not_enough_online_title'), description = lib.locale('crew.not_enough_online', FIGHT_SIZE), type = 'error' })
        return
    end

    for i = 1, FIGHT_SIZE do
        modes.leave(sourcesA[i])
        modes.leave(sourcesB[i])
    end

    local mode <const> = modes.getMode('crewfight')
    assert(mode, 'crewfight game mode is not registered')
    -- Each crew is one team of the fight.
    local players, teams = {}, {}
    for i = 1, FIGHT_SIZE do
        players[#players + 1] = sourcesA[i]
        players[#players + 1] = sourcesB[i]
        teams[sourcesA[i]] = 'a'
        teams[sourcesB[i]] = 'b'
    end
    games.create(mode, players, { teams = teams })

    for i = 1, FIGHT_SIZE do
        lib.notify(sourcesA[i], { title = lib.locale('crew.match_starting_title'), description = lib.locale('crew.match_starting'), type = 'success' })
        lib.notify(sourcesB[i], { title = lib.locale('crew.match_starting_title'), description = lib.locale('crew.match_starting'), type = 'success' })
    end
end)

AddEventHandler('onResourceStart', function(resourceName)
    if resourceName ~= lib.resourceName then return end

    loadCrews()
end)
