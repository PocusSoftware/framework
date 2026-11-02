local games = require('core.server.gamemodes.games')

local NOOP <const> = function() end

--- Players inside a mode's `options.safezone` are ghosted and can not fight (client/zone.lua).
---@type GameZoneOptions
local SAFEZONE_EVENTS <const> = {
    onEnter = function(player, entity)
        if player and entity == GetPlayerPed(tostring(player)) then
            lib.emitClient(player, lib.CLIENT_EVENT.ZONE_ENTERED, {})
        end
    end,
    onExit = function(player, entity)
        if player and entity == GetPlayerPed(tostring(player)) then
            lib.emitClient(player, lib.CLIENT_EVENT.ZONE_EXITED, {})
        end
    end,
}

---@class GameModeEvents
local events = {
    --- Before the first players join, set up per-game state here.
    ---@type fun(gameId: integer)
    gameCreated = NOOP,
    --- After the lobby countdown, or right after creation without a lobby.
    ---@type fun(gameId: integer)
    gameStarted = NOOP,
    --- After every player left. `result` is nil when the game emptied out.
    ---@type fun(gameId: integer, result: GameResult?)
    gameEnded = NOOP,
    ---@type fun(gameId: integer, player: integer)
    playerJoined = NOOP,
    --- Runs before `onDeath` is applied.
    ---@type fun(gameId: integer, player: integer, killer: integer?, weapon: number?)
    playerDied = NOOP,
    ---@type fun(gameId: integer, player: integer)
    playerLeft = NOOP,
    ---@type fun(gameId: integer, round: integer)
    roundStarted = NOOP,
    ---@type fun(gameId: integer, round: integer)
    roundEnded = NOOP,
    --- After the last round. Call `endGame` with the result, or the game ends without one.
    ---@type fun(gameId: integer)
    matchEnded = NOOP,
    ---@type fun(gameId: integer, vehicle: integer, owner: integer?)
    vehicleSpawned = NOOP,
    ---@type fun(gameId: integer, team: string, score: integer)
    teamScored = NOOP,
}

---@alias JoinPolicy
---| 'open' Players can join any time while there is room.
---| 'lobby' Players can join only during the lobby countdown.
---| 'closed' Only the players the game was created with.

---@alias DeathPolicy
---| 'respawn' Respawns the player at their spawn point.
---| 'endRound' Ends the round. Only one death per round counts.
---| 'none' The mode handles it in `playerDied`.

---@class RoundConfig
---@field count integer
---@field duration integer ms, 0 for endless rounds that only the mode ends with `endRound`

---@class PlayerVehicleConfig
---@field model string | integer
---@field type VehicleType?
---@field plate string?

---@class RewardRange
---@field min integer
---@field max integer

---@class Reward
---@field xp RewardRange?
---@field money RewardRange? Paid into the mode's `economy` wallet, ignored without one.

---@class GameModeRewards
---@field kill Reward?
---@field win Reward?

---@class TeamConfig
---@field id string
---@field label string
---@field spawnPoints vector4[]? Defaults to the mode's `spawnPoints`.
---@field hudColour integer? HUD colour id of the team's rows on the scoreboard card.

---@class ScoreboardEntry
---@field text string? shown next to the rank
---@field colour integer? HUD colour id of the row

---@class SpawnOptions
---@field model string? Ped model, defaults to the freemode ped with the saved appearance.
---@field health integer? Max health the player spawns with, 200 by default.
---@field armour integer? 0 by default.
---@field invincible boolean? Takes no damage until the next spawn.
---@field frozen boolean? Stays in place without control until the next spawn.
---@field loadout string[]? Replaces the mode's `loadout` for this spawn.

---@class GameModeSafezone
---@field coords vector3|vector4
---@field radius number

--- Open table: core reads the fields below, addons read their own keys.
---@class GameModeOptions
---@field safezone GameModeSafezone? A spawn safezone, added to every game: players in it are ghosted and can not fight.
---@field weaponShop boolean? The weapon shop addon is open, paid from the mode's `economy`.
---@field quickActions boolean? The quick actions addon (medkit, armour hotkeys) works.
---@field radio boolean? The radio animation of the settings menu can be played.
---@field noMouseSteering boolean? Mouse steering is disabled in vehicles, it is allowed otherwise.
---@field overheadIds boolean? Overhead player ids are shown, true unless set to false.
---@field music string? Music event the music addon starts the game with, one of its playlist.
---@field [string] any

---@class GameModeData
---@field id string
---@field label string
---@field requiredPlayers integer
---@field maxPlayers integer?
---@field joinPolicy JoinPolicy? Defaults to `open`.
---@field lobby boolean? Waits `Gamemodes.lobbyCountdown` seconds before the game starts.
---@field onDeath DeathPolicy? Defaults to `endRound` with rounds, `respawn` otherwise.
---@field spawnPoints SpawnPoints?
---@field loadout (string[] | fun(gameId: integer, player: integer): string[]?)? Weapons given on every spawn.
---@field spawnOptions (fun(gameId: integer, player: integer): SpawnOptions?)? Per player spawn settings, e.g. a different ped model.
---@field hud boolean? Draws the generic game timer bars (round, time, team scores), defaults to true.
---@field firstPerson boolean? Locks the camera to first person.
---@field vehicles VehicleSpawn[]? Spawned when the game (or each round) starts, removed when the round ends.
---@field playerVehicle (PlayerVehicleConfig | fun(gameId: integer, player: integer): PlayerVehicleConfig)? Spawned for every player at their spawn point, who is seated once spawned.
---@field rounds RoundConfig?
---@field countdown boolean? Shows the 3-2-1 countdown on every spawn, always on with `rounds`.
---@field teams TeamConfig[]? Players are split over these teams, onto the smallest one (a random one on a tie) unless `create` assigns them.
---@field friendlyFire boolean? Teammates can damage each other. Teammate kills never count as kills.
---@field scoreLimit integer? With `teams`, the first team to this many kills wins the game.
---@field events GameModeEvents?
---@field scoreboard (fun(gameId: integer, player: integer): ScoreboardEntry?)? What a player's row shows, kills by default.
---@field economy string? Wallet id from `Economies` in the economy addon's server/config.lua. Modes without one have no money.
---@field group string? Stats and leaderboard group, defaults to the mode id. Related modes share one.
---@field store string? Data store for `games.getData`, defaults to the mode id. Related modes share one.
---@field persistent boolean? One game that starts with the mode and never ends on its own, not even when it empties out. Needs `maxPlayers`, the `open` join policy, no `lobby` and no `rounds`.
---@field rewards GameModeRewards?
---@field noCrits boolean? Normalizes headshot damage down to bodyshot damage (no crit bonus).
---@field headshotOnly boolean? Ignores non-headshot damage entirely (no health loss, no kills).
---@field noWeaponDamage boolean? Weapons deal no damage of their own, the mode deals every hit.
---@field noDamage boolean? Players take no damage at all, from weapons, falls or anything else.
---@field damageMultiplier number? Scales the damage of every weapon and melee hit, 1.0 by default.
---@field options GameModeOptions? Settings that addons read, synced to the mode's players (client: `lib.gamemode.option`).

---@class GameMode : GameModeData
---@field hud boolean
---@field firstPerson boolean
---@field maxPlayers integer
---@field joinPolicy JoinPolicy
---@field lobby boolean
---@field countdown boolean
---@field onDeath DeathPolicy
---@field noCrits boolean
---@field headshotOnly boolean
---@field noWeaponDamage boolean
---@field noDamage boolean
---@field damageMultiplier number
---@field friendlyFire boolean
---@field group string
---@field store string
---@field persistent boolean
---@field options GameModeOptions
---@field events GameModeEvents
---@field gameIds integer[]
---@field queue integer[]
local gamemodeApi = {}

---@param player integer
function gamemodeApi:enqueue(player)
    self.queue[#self.queue + 1] = player
end

---@param player integer
function gamemodeApi:dequeue(player)
    local queue = self.queue
    for i = 1, #queue do
        if queue[i] == player then
            table.remove(queue, i)
            return
        end
    end
end

--- Takes the first `requiredPlayers` players out of the queue once there are enough.
---@return integer[]?
function gamemodeApi:takePlayers()
    local queue = self.queue
    local requiredPlayers = self.requiredPlayers

    if #queue < requiredPlayers then
        return nil
    end

    local queueSize = #queue
    local gamePlayers = table.move(queue, 1, requiredPlayers, 1, {})
    table.move(queue, requiredPlayers + 1, queueSize, 1)

    for i = queueSize - requiredPlayers + 1, queueSize do
        queue[i] = nil
    end

    return gamePlayers
end

---@type table<string, GameMode>
local gamemodes = {}
---@type table<integer, string>
local playerToQueue = {}
---@type table<string, string[]>
local resourceToGamemodes = {}

--- Tells everyone waiting in the queue of `gamemode` how many players are in it.
---@param gamemode GameMode
local function syncQueue(gamemode)
    local queue = gamemode.queue
    for i = 1, #queue do
        lib.emitClient(queue[i], lib.CLIENT_EVENT.GAME_QUEUE, {
            label = gamemode.label,
            queued = #queue,
            required = gamemode.requiredPlayers,
        })
    end
end

---@param data GameModeData
local function register(data)
    local id = data.id
    gamemodes[id] = setmetatable({
        id = id,
        label = data.label,
        requiredPlayers = data.requiredPlayers,
        maxPlayers = data.maxPlayers or data.requiredPlayers,
        joinPolicy = data.joinPolicy or 'open',
        lobby = data.lobby or false,
        onDeath = data.onDeath or (data.rounds and 'endRound' or 'respawn'),
        spawnPoints = data.spawnPoints,
        loadout = data.loadout,
        spawnOptions = data.spawnOptions,
        hud = data.hud ~= false,
        firstPerson = data.firstPerson or false,
        vehicles = data.vehicles,
        playerVehicle = data.playerVehicle,
        rounds = data.rounds,
        countdown = data.countdown or data.rounds ~= nil,
        teams = data.teams,
        friendlyFire = data.friendlyFire or false,
        scoreLimit = data.scoreLimit,
        noCrits = data.noCrits or false,
        headshotOnly = data.headshotOnly or false,
        noWeaponDamage = data.noWeaponDamage or data.headshotOnly or data.noDamage or false,
        noDamage = data.noDamage or false,
        damageMultiplier = data.damageMultiplier or 1.0,
        economy = data.economy,
        group = data.group or id,
        store = data.store or id,
        persistent = data.persistent or false,
        rewards = data.rewards,
        scoreboard = data.scoreboard,
        options = data.options or {},
        gameIds = {},
        queue = {},
        events = setmetatable(data.events or {}, {
            __index = events,
        }),
    }, {
        __index = gamemodeApi,
    })

    local gamemode = gamemodes[id]
    local safezone = gamemode.options.safezone
    if safezone then
        local modeCreated = gamemode.events.gameCreated
        gamemode.events.gameCreated = function(gameId)
            games.addZone(gameId, 'sphere', { coords = safezone.coords, radius = safezone.radius }, SAFEZONE_EVENTS)
            modeCreated(gameId)
        end
    end

    local resource = GetInvokingResource()
    if resource ~= nil then
        local resourceGamemodes = resourceToGamemodes[resource] or {}
        resourceGamemodes[#resourceGamemodes + 1] = id
        resourceToGamemodes[resource] = resourceGamemodes
    end

    if data.persistent then
        assert(data.maxPlayers and not data.rounds and not data.lobby and (data.joinPolicy or 'open') == 'open',
            ('persistent mode %s needs maxPlayers, the open join policy, no lobby and no rounds'):format(id))
        -- After the mode file has run, its `gameCreated` may use locals declared below `register`.
        SetTimeout(0, function()
            if gamemodes[id] ~= nil then
                games.create(gamemodes[id], {})
            end
        end)
    end
end

---@param id string
---@param player unknown
local function join(id, player)
    player = math.tointeger(tonumber(player)) --[[@as integer]]

    local gamemode = gamemodes[id]
    if gamemode == nil then
        print(('player %s tried to join unknown gamemode %s'):format(player, id))
        return
    end

    print(('player %s is joining gamemode %s'):format(player, id))

    for i = 1, #gamemode.gameIds do
        if games.join(gamemode.gameIds[i], player) then
            return
        end
    end

    -- Persistent modes have their one game only, no queue for a second one.
    if gamemode.persistent then
        lib.notify(player, { title = gamemode.label, description = lib.locale('gamemodes.full'), type = 'error' })
        return
    end

    print('queueing player')
    gamemode:enqueue(player)
    playerToQueue[player] = id

    local players = gamemode:takePlayers()
    if players == nil then
        print('not enough players, waiting in queue')
        syncQueue(gamemode)
        return
    end

    print('have enough players, creating game')
    for i = 1, #players do
        playerToQueue[players[i]] = nil
        lib.emitClient(players[i], lib.CLIENT_EVENT.GAME_QUEUE, {})
    end
    syncQueue(gamemode)

    games.create(gamemode, players)
end

---@param id string
---@return GameMode?
local function getMode(id)
    return gamemodes[id]
end

--- Stats groups of every registered mode, without duplicates.
---@return string[]
local function getGroups()
    local groups, seen = {}, {}
    for _, gamemode in pairs(gamemodes) do
        local group = gamemode.group
        if not seen[group] then
            seen[group] = true
            groups[#groups + 1] = group
        end
    end
    return groups
end

---@class GameModeListing
---@field id string
---@field label string
---@field players integer playing or queued
---@field maxPlayers integer

--- Every registered mode by label, and the one the player plays or queues for.
---@param player unknown
---@return GameModeListing[] listings
---@return string? current
local function list(player)
    player = math.tointeger(tonumber(player)) --[[@as integer]]

    local listings = {}
    for id, gamemode in pairs(gamemodes) do
        local players = #gamemode.queue
        for i = 1, #gamemode.gameIds do
            players += #(games.getPlayers(gamemode.gameIds[i]) or {})
        end
        listings[#listings + 1] = { id = id, label = gamemode.label, players = players, maxPlayers = gamemode.maxPlayers }
    end
    table.sort(listings, function(a, b) return a.label < b.label end)

    local gameId = games.getFromPlayer(player)
    local mode = gameId and games.getMode(gameId)
    return listings, playerToQueue[player] or (mode and mode.id)
end

---@param player unknown
local function leave(player)
    player = math.tointeger(tonumber(player)) --[[@as integer]]

    local id = playerToQueue[player]
    if id ~= nil then
        playerToQueue[player] = nil

        local gamemode = gamemodes[id]
        if gamemode ~= nil then
            gamemode:dequeue(player)
            lib.emitClient(player, lib.CLIENT_EVENT.GAME_QUEUE, {})
            syncQueue(gamemode)
        end

        return
    end

    games.leave(player)
end

AddEventHandler('playerDropped', function()
    leave(source)
end)

AddEventHandler('onResourceStop', function(resource)
    local resourceGamemodes = resourceToGamemodes[resource]
    if resourceGamemodes == nil then
        return
    end

    resourceToGamemodes[resource] = nil
    for i = 1, #resourceGamemodes do
        local gamemode = gamemodes[resourceGamemodes[i]]
        gamemodes[resourceGamemodes[i]] = nil

        if gamemode ~= nil then
            for queued, queuedId in pairs(playerToQueue) do
                if queuedId == gamemode.id then
                    playerToQueue[queued] = nil
                end
            end

            local gameIds = table.move(gamemode.gameIds, 1, #gamemode.gameIds, 1, {})
            for j = 1, #gameIds do
                games.endGame(gameIds[j])
            end
        end
    end
end)

return {
    register = register,
    join = join,
    leave = leave,
    getMode = getMode,
    getGroups = getGroups,
    list = list,
}
