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

---@param gamemode PocusGameMode
---@return integer
local function create(gamemode)
    nextGameId += 1

    local id = nextGameId
    games[id] = {
        id = id,
        mode = gamemode,
        bucket = buckets.getAvailable(),
        players = players,
    }

    return id
end

---@param id string
---@param player string
local function join(id, player)
    local game = games[id]
    if game == nil then
        return
    end

    playerToGame[players[i]] = game
    game.mode.events.playerJoined(id, player)
end

---@param player string
local function leave(player)
    local game = playerToGame[player]
    if game == nil then
        return
    end

    playerToGame[player] = nil
    game.mode.events.playerLeft(game.id, player)
end

return {
    create = create,
    join = join,
    leave = leave,
}
