local config = elib.require('shared.config')
local buckets = elib.require('server.gamemodes.buckets')

---@class PocusGame
---@field id integer
---@field mode PocusGameMode
---@field bucket integer
---@field players string[]
local gameApi = {}

local nextGameId = 0
---@type table<integer, PocusGame>
local games = {}
---@type table<string, PocusGame>
local playerToGame = {}

---@param player unknown
---@return integer?
local function getFromPlayer(player)
    player = tostring(player)

    local game = playerToGame[player]
    return game and game.id or nil
end

---@param gamemode PocusGameMode
---@return integer
local function create(gamemode)
    nextGameId += 1

    local id = nextGameId
    games[id] = {
        id = id,
        mode = gamemode,
        bucket = buckets.getAvailable(),
        players = {},
    }

    gamemode.events.gameStarted(id)
    return id
end

---@param id integer
---@param player unknown
---@return boolean
local function join(id, player)
    player = tostring(player)

    local game = games[id]
    if game == nil or #game.players >= game.mode.maxPlayers then
        print(('player %s could not join'):format(player))
        return false
    end

    print(('switching player %s bucket and making them join'):format(player))
    playerToGame[player] = game
    SetPlayerRoutingBucket(player, game.bucket)
    game.mode.events.playerJoined(id, player)
    return true
end

---@param player unknown
local function leave(player)
    player = tostring(player)

    local game = playerToGame[player]
    if game == nil then
        return
    end

    playerToGame[player] = nil
    SetPlayerRoutingBucket(player, 0)
    game.mode.events.playerLeft(game.id, player)
    TriggerClientEvent('pocus_framework:client:spawn', config.Safezone.coords)
end

return {
    getFromPlayer = getFromPlayer,
    create = create,
    join = join,
    leave = leave,
}
