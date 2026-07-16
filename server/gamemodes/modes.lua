local games = elib.require('server.gamemodes.games')

local NOOP <const> = function() end

---@alias PocusGameModeSpawnPoints
---| vector4
---| vector4[]
---| vector4[][]

---@param spawnPoints PocusGameModeSpawnPoints
---@return integer?
local function getRequiredPlayers(spawnPoints)
    if type(spawnPoints) == 'vector4' then
        return nil
    end

    local count = 0

    for i = 1, #spawnPoints do
        local point = spawnPoints[i]

        if type(point) == 'vector4' then
            count += 1
        else
            count += #point
        end
    end

    return count
end

---@class PocusGameModeEvents
local events = {
    ---@type fun(gameId: integer, player: string)
    playerJoined = NOOP,
    ---@type fun(gameId: integer, player: string)
    playerLeft = NOOP,
    ---@type fun(gameId: integer)
    gameStarted = NOOP,
}

---@class PocusGameModeData
---@field id string
---@field label string
---@field spawnPoints PocusGameModeSpawnPoints
---@field events PocusGameModeEvents?

---@class PocusGameMode : PocusGameModeData
---@field gameId integer?
---@field requiredPlayers integer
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

    for i = 1, requiredPlayers do
        self.queue[queueSize - i] = nil
    end

    return gamePlayers
end

---@type table<string, PocusGameMode>
local gamemodes = {}
---@type table<string, string>
local playerToQueue = {}
---@type table<string, string[]>
local resourceToGamemodes = {}

---@param data PocusGameModeData
local function register(data)
    local id = data.id
    gamemodes[id] = setmetatable({
        id = id,
        label = data.label,
        spawnPoints = data.spawnPoints,
        requiredPlayers = getRequiredPlayers(data.spawnPoints),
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

    if gamemode.requiredPlayers == -1 then
        local gameId = gamemode.gameId
        if gameId == nil then
            gameId = games.create(gamemode)
            gamemode.gameId = gameId
        end

        games.join(gameId, player)

        return
    end

    gamemode:enqueue(player)

    local players = gamemode:getPlayers()
    if players == nil then
        playerToQueue[player] = id
        return
    end

    local gameId = games.create(gamemode)

    for i = 1, #players do
        local curPlayer = players[i]
        playerToQueue[curPlayer] = nil
        games.join(gameId, curPlayer)
    end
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
}
