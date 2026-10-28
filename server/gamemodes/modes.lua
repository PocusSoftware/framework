local games = require('server.gamemodes.games')

local NOOP <const> = function() end

---@class GameModeEvents
local events = {
    ---@type fun(gameId: integer)
    gameStarted = NOOP,
    ---@type fun(gameId: integer, player: string)
    playerJoined = NOOP,
    ---@type fun(gameId: integer, player: string, killer: string?, weapon: number?)
    playerDied = NOOP,
    ---@type fun(gameId: integer, player: string)
    playerLeft = NOOP,
    ---@type fun(gameId: integer, round: integer)
    roundStarted = NOOP,
    ---@type fun(gameId: integer, round: integer)
    roundEnded = NOOP,
    ---@type fun(gameId: integer)
    matchEnded = NOOP,
    ---@type fun(gameId: integer, vehicle: integer, owner: string?)
    vehicleSpawned = NOOP,
}

---@class RoundConfig
---@field count integer
---@field duration integer ms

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

---@class GameModeData
---@field id string
---@field label string
---@field requiredPlayers integer
---@field maxPlayers integer?
---@field locked boolean?
---@field spawnPoints SpawnPoints?
---@field loadout string[]?
---@field vehicles VehicleSpawn[]? Spawned when the game (or each round) starts, removed when the round ends.
---@field playerVehicle PlayerVehicleConfig? Spawned for every player at their spawn point, who is seated once spawned.
---@field rounds RoundConfig?
---@field events GameModeEvents?
---@field economy string? Wallet id from `Economies` in server/config.lua. Modes without one have no money.
---@field group string? Stats and leaderboard group, defaults to the mode id. Related modes share one.
---@field rewards GameModeRewards?
---@field noCrits boolean? Normalizes headshot damage down to bodyshot damage (no crit bonus).
---@field headshotOnly boolean? Ignores non-headshot damage entirely (no health loss, no kills).

---@class GameMode : GameModeData
---@field maxPlayers integer
---@field locked boolean
---@field noCrits boolean
---@field headshotOnly boolean
---@field group string
---@field gameIds integer[]
---@field queue { [integer]: string, [string]: integer }
local gamemodeApi = {}

---@param player string
function gamemodeApi:enqueue(player)
    local index = #self.queue + 1
    self.queue[index] = player
    self.queue[player] = index
end

---@param player string
function gamemodeApi:dequeue(player)
    local index = self.queue[player]
    if index == nil then
        return
    end
    self.queue[player] = nil
    self.queue[index] = nil
end

---@return string[]?
function gamemodeApi:getPlayers()
    local queue = self.queue
    local queueSize = #queue
    local requiredPlayers = self.requiredPlayers

    if queueSize < requiredPlayers then
        return nil
    end

    local gamePlayers = {}
    for i = 1, requiredPlayers do
        gamePlayers[i] = queue[i]
    end

    for i = requiredPlayers + 1, queueSize do
        queue[i - requiredPlayers] = queue[i]
    end

    local remaining = queueSize - requiredPlayers
    for i = remaining + 1, queueSize do
        self.queue[i] = nil
    end

    return gamePlayers
end

---@type table<string, GameMode>
local gamemodes = {}
---@type table<string, string>
local playerToQueue = {}
---@type table<string, string[]>
local resourceToGamemodes = {}

---@param data GameModeData
local function register(data)
    local id = data.id
    gamemodes[id] = setmetatable({
        id = id,
        label = data.label,
        requiredPlayers = data.requiredPlayers,
        maxPlayers = data.maxPlayers or data.requiredPlayers,
        locked = data.locked or false,
        spawnPoints = data.spawnPoints,
        loadout = data.loadout,
        vehicles = data.vehicles,
        playerVehicle = data.playerVehicle,
        rounds = data.rounds,
        noCrits = data.noCrits or false,
        headshotOnly = data.headshotOnly or false,
        economy = data.economy,
        group = data.group or id,
        rewards = data.rewards,
        gameIds = {},
        queue = {},
        events = setmetatable(data.events, {
            __index = events,
        }),
    }, {
        __index = gamemodeApi,
    })

    local resource = GetInvokingResource()
    if resource ~= nil then
        local resourceGamemodes = resourceToGamemodes[resource] or {}
        resourceGamemodes[#resourceGamemodes + 1] = id
        resourceToGamemodes[resource] = resourceGamemodes
    end
end

---@param id string
---@param player unknown
local function join(id, player)
    player = tostring(player)

    local gamemode = gamemodes[id]
    if gamemode == nil then
        print(('player %s tried to join unknown gamemode %s'):format(player, id))
        return
    end

    print(('player %s is joining gamemode %s'):format(player, id))

    if not gamemode.locked then
        print('searching for locked game')
        for i = 1, #gamemode.gameIds do
            local gameId = gamemode.gameIds[i]

            if games.join(gameId, player) then
                return
            end
        end
    end

    print('queueing player')
    gamemode:enqueue(player)

    local players = gamemode:getPlayers()
    if players == nil then
        print('not enough players, adding to queue')
        playerToQueue[player] = id
        return
    end

    print('have enough players, creating game')
    local gameId = games.create(gamemode)
    gamemode.gameIds[#gamemode.gameIds + 1] = gameId

    for i = 1, #players do
        local curPlayer = players[i]
        print(('adding %s to game'):format(curPlayer))
        playerToQueue[curPlayer] = nil
        games.join(gameId, curPlayer)
    end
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

---@param player unknown
local function leave(player)
    player = tostring(player)

    local id = playerToQueue[player]
    if id ~= nil then
        playerToQueue[player] = nil

        local gamemode = gamemodes[id]
        if gamemode ~= nil then
            gamemodes[id]:dequeue(player)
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
        gamemodes[resourceGamemodes[i]] = nil
    end
end)

return {
    register = register,
    join = join,
    leave = leave,
    getMode = getMode,
    getGroups = getGroups,
}
