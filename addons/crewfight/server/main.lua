local config = require('addons.crewfight.config.shared')
local serverConfig = require('addons.crewfight.config.server')

local GetGameTimer = GetGameTimer

local games = core.game
local FIGHT_SIZE <const> = serverConfig.Fight.size
local CHALLENGE_TIMEOUT <const> = serverConfig.Fight.challengeTimeout * 1000

---@type table<integer, { fromCrewId: integer, owner: integer, expires: integer }> target crew id -> challenge
local pendingChallenges = {}

---@type table<integer, { crew: integer, expires: integer }>
local ready = {}

local function notice(source, key)
    lib.notify(source, { title = lib.locale('crewfight.title'), description = lib.locale('crewfight.' .. key), type = 'info' })
end

---@param src integer
---@param crew Crew
local function volunteered(src, crew)
    local entry = ready[src]
    return entry and entry.crew == crew.id and entry.expires > GetGameTimer()
end

---@param crew Crew
local function lineup(crew)
    ---@type integer[]
    local players = {}
    for _, pid in ipairs(crew.members) do
        local src = lib.resolvePlayerId(pid)
        if src and (pid == crew.owner or volunteered(src, crew)) and not games.getFromPlayer(src) then
            players[#players + 1] = src
            if #players == FIGHT_SIZE then break end
        end
    end
    return players
end

---@param id integer
local function activeChallenge(id)
    local challenge = pendingChallenges[id]
    if challenge and challenge.expires > GetGameTimer() then
        local from = core.crews.get(challenge.fromCrewId)
        if from and from.owner == challenge.owner then return from end
    end
end

function core.crews.fightStatus(crew, source)
    local challenger = activeChallenge(crew.id)
    return {
        count = #lineup(crew),
        size = FIGHT_SIZE,
        ready = volunteered(source, crew),
        challenger = challenger and challenger.name,
    }
end

lib.addCommand('factionready', function(source)
    local crew = core.crews.ofPlayer(source)
    if not crew then return notice(source, 'join_first') end
    if crew.owner == core.db.getPermanentId(source) then return notice(source, 'leader') end
    if volunteered(source, crew) then
        ready[source] = nil
        return notice(source, 'withdrawn')
    end
    if games.getFromPlayer(source) then return notice(source, 'busy') end
    ready[source] = { crew = crew.id, expires = GetGameTimer() + 300000 }
    notice(source, 'ready')
end)

AddEventHandler('playerDropped', function()
    local src = math.tointeger(tonumber(source))
    if src then ready[src] = nil end
end)

lib.addCommand('factiondeclinechallenge', function(source, args)
    local crew = core.crews.ofPlayer(source)
    if not crew then return end
    local from = activeChallenge(crew.id)
    if from and (not args[1] or args[1] == from.name) and crew.owner == core.db.getPermanentId(source) then
        pendingChallenges[crew.id] = nil
        notice(source, 'declined')
    end
end)

core.gamemode.register({
    id = 'crewfight',
    options = { radioAnimation = false },
    label = lib.locale('crewfight.label', FIGHT_SIZE, FIGHT_SIZE),
    requiredPlayers = FIGHT_SIZE * 2,
    joinPolicy = 'closed',
    manualOnly = true,
    loadout = { 'weapon_appistol' },
    extensions = { economy = { rewards = serverConfig.Rewards.crewfight } },
    teams = {
        { id = 'a', label = lib.locale('crewfight.team_a'), spawnPoints = config.Arena.teamA, hudColour = 9 },
        { id = 'b', label = lib.locale('crewfight.team_b'), spawnPoints = config.Arena.teamB, hudColour = 15 },
    },
    scoreLimit = serverConfig.Fight.scoreLimit,
    events = {
        teamScored = function(gameId)
            local a, b = games.getTeamScore(gameId, 'a'), games.getTeamScore(gameId, 'b')
            local score = lib.locale('crewfight.team_score', games.getTeamLabel(gameId, 'a'), a, b, games.getTeamLabel(gameId, 'b'))
            for _, player in ipairs(games.getPlayers(gameId) or {}) do
                lib.notify(player, { title = lib.locale('crewfight.title'), description = score, type = 'info' })
            end
        end,

        playerLeft = function(gameId)
            games.endGame(gameId, {
                notify = { title = lib.locale('crewfight.match_ended_title'), description = lib.locale('crewfight.match_ended'), type = 'error' },
            })
        end,
    },
})

lib.addCommand({ 'factionchallenge', 'crewchallenge' }, {
    help = lib.locale('commands.crewchallenge.help'),
    params = {
        { name = 'name', type = 'string', help = lib.locale('commands.crewchallenge.name_help') },
    },
}, function(source, args)
    local pid = core.db.getPermanentId(source)
    local crew = core.crews.ofPlayer(source)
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

    local target = core.crews.findByName(args.name)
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

    if activeChallenge(target.id) then return notice(source, 'pending') end
    if not lib.resolvePlayerId(target.owner) then return notice(source, 'offline') end
    if games.getFromPlayer(source) then return notice(source, 'busy') end
    if #lineup(crew) < FIGHT_SIZE then return notice(source, 'short') end
    pendingChallenges[target.id] = { fromCrewId = crew.id, owner = crew.owner, expires = GetGameTimer() + CHALLENGE_TIMEOUT }

    lib.notify(source, { title = lib.locale('crew.challenge_sent_title'), description = lib.locale('crew.challenge_sent', target.name), type = 'success' })

    local targetOwnerSource = core.db.getSourceFromPermanentId(target.owner)
    if targetOwnerSource then
        lib.notify(targetOwnerSource, { title = lib.locale('crew.challenge_received_title'), description = lib.locale('crew.challenge_received', crew.name), type = 'info' })
    end
end)

lib.addCommand({ 'factionacceptchallenge', 'crewacceptchallenge' }, {
    help = lib.locale('commands.crewacceptchallenge.help'),
}, function(source, args)
    local pid = core.db.getPermanentId(source)
    local crew = core.crews.ofPlayer(source)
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

    local challenger = activeChallenge(crew.id)
    if not challenger then
        pendingChallenges[crew.id] = nil
        lib.notify(source, { title = lib.locale('crew.challenge_expired_title'), description = lib.locale('crew.challenge_expired'), type = 'error' })
        return
    end

    if args[1] and args[1] ~= challenger.name then return notice(source, 'changed') end
    local sourcesA, sourcesB = lineup(challenger), lineup(crew)
    if sourcesA[1] ~= lib.resolvePlayerId(challenger.owner) or sourcesB[1] ~= source
    or #sourcesA < FIGHT_SIZE or #sourcesB < FIGHT_SIZE then
        return notice(source, 'short')
    end

    for id, pending in pairs(pendingChallenges) do
        if id == crew.id or id == challenger.id or pending.fromCrewId == crew.id or pending.fromCrewId == challenger.id then
            pendingChallenges[id] = nil
        end
    end
    for i = 1, FIGHT_SIZE do
        ready[sourcesA[i]], ready[sourcesB[i]] = nil, nil
        core.gamemode.leave(sourcesA[i])
        core.gamemode.leave(sourcesB[i])
    end

    local mode <const> = core.gamemode.getMode('crewfight') --[[@as GameMode]]
    ---@type integer[], table<integer, string>
    local players, teams = {}, {}
    for i = 1, FIGHT_SIZE do
        players[#players + 1] = sourcesA[i]
        players[#players + 1] = sourcesB[i]
        teams[sourcesA[i]] = 'a'
        teams[sourcesB[i]] = 'b'
    end
    games.create(mode, players, { teams = teams, teamLabels = { a = challenger.name, b = crew.name } })

    for i = 1, FIGHT_SIZE do
        lib.notify(sourcesA[i], { title = lib.locale('crew.match_starting_title'), description = lib.locale('crew.match_starting'), type = 'success' })
        lib.notify(sourcesB[i], { title = lib.locale('crew.match_starting_title'), description = lib.locale('crew.match_starting'), type = 'success' })
    end
end)

lib.hook.on('crew:memberLeft', function(pid)
    local src = core.db.getSourceFromPermanentId(pid)
    if src then ready[src] = nil end
end)

lib.hook.on('crew:deleted', function(crewId)
    pendingChallenges[crewId] = nil
end)
