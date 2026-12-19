local store = require('core.server.gamemodes.games.state')

local games, playerToGame, toPlayer, pushIndexed, removeIndexed, syncState in store

---@param mode GameMode
---@return table<string, GameTeam>?
local function createTeams(mode)
    local configs = mode.teams
    if configs == nil then
        return nil
    end

    ---@type table<string, GameTeam>
    local teams = {}
    for i = 1, #configs do
        local teamConfig = configs[i]
        teams[teamConfig.id] = {
            id = teamConfig.id,
            label = teamConfig.label,
            spawnPoints = teamConfig.spawnPoints,
            players = {},
            playerIndex = {},
            score = 0,
        }
    end
    return teams
end

---@param game Game
---@return string
local function smallestTeam(game)
    local configs = game.mode.teams --[[@as TeamConfig[] ]]
    local teams = game.teams --[[@as table<string, GameTeam>]]
    ---@type string[]
    local tied = {}
    ---@type integer?
    local fewest
    for i = 1, #configs do
        local id = configs[i].id
        local count = #teams[id].players
        if fewest == nil or count < fewest then
            fewest = count
            tied = { id }
        elseif count == fewest then
            tied[#tied + 1] = id
        end
    end
    return tied[math.random(#tied)]
end

---@param game Game
---@param player integer
---@param teamId string?
local function assignTeam(game, player, teamId)
    local teams = game.teams --[[@as table<string, GameTeam>]]
    local current = game.playerTeam[player]
    if current ~= nil then
        local previous = teams[current]
        removeIndexed(previous.players, previous.playerIndex, player)
    end

    local team = teamId and teams[teamId]
    if not team then
        game.playerTeam[player] = nil
    else
        pushIndexed(team.players, team.playerIndex, player)
        game.playerTeam[player] = team.id
    end

    syncState(game)
end

---@param player integer|string
---@return string? teamId
local function getTeam(player)
    player = toPlayer(player)
    local game = playerToGame[player]
    return game and game.playerTeam[player]
end

---@param player integer|string
---@param teamId string
---@return boolean
local function setTeam(player, teamId)
    player = toPlayer(player)
    local game = playerToGame[player]
    if game == nil or game.teams == nil or game.teams[teamId] == nil then
        return false
    end

    assignTeam(game, player, teamId)
    return true
end

---@param id integer
---@param teamId string
---@return integer[]?
local function getTeamPlayers(id, teamId)
    local team = games[id]?.teams?[teamId]
    return team?.players
end

---@param id integer
---@param teamId string
---@return integer?
local function getTeamScore(id, teamId)
    local team = games[id]?.teams?[teamId]
    return team?.score
end

---@param id integer
---@param teamId string
---@return string?
local function getTeamLabel(id, teamId)
    local team = games[id]?.teams?[teamId]
    return team?.label
end

return {
    getTeamLabel = getTeamLabel,
    createTeams = createTeams,
    smallestTeam = smallestTeam,
    assignTeam = assignTeam,
    getTeam = getTeam,
    setTeam = setTeam,
    getTeamPlayers = getTeamPlayers,
    getTeamScore = getTeamScore,
}
