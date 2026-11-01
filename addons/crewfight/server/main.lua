local config = require('addons.crewfight.shared.config')
local serverConfig = require('addons.crewfight.server.config')

local GetGameTimer = GetGameTimer

local games = lib.game
local FIGHT_SIZE <const> = serverConfig.Fight.size
local CHALLENGE_TIMEOUT <const> = serverConfig.Fight.challengeTimeout * 1000

---@type table<integer, { fromCrewId: integer, expires: integer }> target crew id -> challenge
local pendingChallenges = {}

lib.gamemode.register({
    id = 'crewfight',
    label = lib.locale('crewfight.label', FIGHT_SIZE, FIGHT_SIZE),
    requiredPlayers = FIGHT_SIZE * 2,
    joinPolicy = 'closed',
    loadout = { 'weapon_appistol' },
    rewards = serverConfig.Rewards.crewfight,
    teams = {
        { id = 'a', label = lib.locale('crewfight.team_a'), spawnPoints = config.Arena.teamA, hudColour = 9 }, -- HUD_COLOUR_BLUE
        { id = 'b', label = lib.locale('crewfight.team_b'), spawnPoints = config.Arena.teamB, hudColour = 15 }, -- HUD_COLOUR_ORANGE
    },
    scoreLimit = serverConfig.Fight.scoreLimit,
    events = {
        teamScored = function(gameId)
            local a, b = games.getTeamScore(gameId, 'a'), games.getTeamScore(gameId, 'b')
            for _, player in ipairs(games.getPlayers(gameId) or {}) do
                lib.notify(player, { title = lib.locale('crewfight.title'), description = lib.locale('crewfight.team_score', a, b), type = 'info' })
            end
        end,

        playerLeft = function(gameId)
            games.endGame(gameId, {
                notify = { title = lib.locale('crewfight.match_ended_title'), description = lib.locale('crewfight.match_ended'), type = 'error' },
            })
        end,
    },
})

lib.addCommand('crewchallenge', {
    help = lib.locale('commands.crewchallenge.help'),
    params = {
        { name = 'name', type = 'string', help = lib.locale('commands.crewchallenge.name_help') },
    },
}, function(source, args)
    local pid = lib.db.getPermanentId(source)
    local crew = lib.crews.ofPlayer(source)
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

    local target = lib.crews.findByName(args.name)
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

    local targetOwnerSource = lib.db.getSourceFromPermanentId(target.owner)
    if targetOwnerSource then
        lib.notify(targetOwnerSource, { title = lib.locale('crew.challenge_received_title'), description = lib.locale('crew.challenge_received', crew.name), type = 'info' })
    end
end)

lib.addCommand('crewacceptchallenge', {
    help = lib.locale('commands.crewacceptchallenge.help'),
}, function(source)
    local pid = lib.db.getPermanentId(source)
    local crew = lib.crews.ofPlayer(source)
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

    local challenger = lib.crews.get(challenge.fromCrewId)
    if not challenger or #challenger.members < FIGHT_SIZE or #crew.members < FIGHT_SIZE then
        lib.notify(source, { title = lib.locale('crew.not_enough_members_title'), description = lib.locale('crew.not_enough_members', FIGHT_SIZE), type = 'error' })
        return
    end

    local sourcesA = lib.crews.onlineSources(challenger, FIGHT_SIZE)
    local sourcesB = lib.crews.onlineSources(crew, FIGHT_SIZE)
    if #sourcesA < FIGHT_SIZE or #sourcesB < FIGHT_SIZE then
        lib.notify(source, { title = lib.locale('crew.not_enough_online_title'), description = lib.locale('crew.not_enough_online', FIGHT_SIZE), type = 'error' })
        return
    end

    for i = 1, FIGHT_SIZE do
        lib.gamemode.leave(sourcesA[i])
        lib.gamemode.leave(sourcesB[i])
    end

    local mode <const> = lib.gamemode.getMode('crewfight') --[[@as GameMode]]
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

lib.hook.on('crew:deleted', function(crewId)
    pendingChallenges[crewId] = nil
end)
