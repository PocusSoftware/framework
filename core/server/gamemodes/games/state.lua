---@alias GameState 'lobby' | 'running' | 'ended'

---@class GameTeam
---@field id string
---@field label string
---@field spawnPoints SpawnPoints?
---@field players integer[]
---@field playerIndex table<integer, integer>
---@field score integer

---@class Game
---@field id integer
---@field mode GameMode
---@field bucket integer
---@field state GameState
---@field players integer[]
---@field playerIndex table<integer, integer>
---@field spawnIndex table<integer, integer>
---@field nextSpawnIndex integer
---@field round integer?
---@field roundToken integer
---@field deathHandledForRound integer?
---@field pendingDeath { round: integer, victim: integer, killer: integer?, weapon: number? }?
---@field teams table<string, GameTeam>? nil for modes without `teams`
---@field playerTeam table<integer, string>
---@field roles table<integer, string>
---@field deathCredit table<integer, integer> victim -> killer for the victim's next death
---@field kills table<integer, integer>
---@field deaths table<integer, integer>
---@field earned table<integer, { xp: integer, money: integer }> rewards paid in this game, shown at the end
---@field lobbyEndsAt integer game timer when the lobby countdown ends
---@field roundEndsAt integer? game timer when the current round runs out
---@field data table<string, any> mode state synced to every player, see `setState`
---@field zones CColshape[] removed with the game
---@field spawnedOnStart table<integer, boolean>? players `gameStarted` spawned itself, only while it runs
---@field ecs GameEcs?
local gameApi = {}

---@type table<integer, Game>
local games = {}
---@type table<integer, Game>
local playerToGame = {}

---@param player unknown
---@return integer
local function toPlayer(player)
    return math.tointeger(tonumber(player)) --[[@as integer]]
end

---@param player unknown
---@return integer?
local function getFromPlayer(player)
    local game = playerToGame[toPlayer(player)]
    return game?.id
end

---@return boolean
local function hasPlayersInGames()
    return next(playerToGame) ~= nil
end

---@param id integer
---@return integer[]?
local function getPlayers(id)
    local game = games[id]
    return game?.players
end

---@param id integer
---@return integer?
local function getBucket(id)
    local game = games[id]
    return game?.bucket
end

---@param id integer
---@return GameMode?
local function getMode(id)
    local game = games[id]
    return game?.mode
end

---@param id integer
---@param event string
---@param payload table
local function emit(id, event, payload)
    local game = games[id]
    if game == nil then
        return
    end

    local players = game.players
    for i = 1, #players do
        lib.emitClient(players[i], event, payload)
    end
end

---@param id integer
---@param delay integer ms
---@param handler fun()
---@param scope ('game' | 'round')? `round` also drops the timer once the core round changes, default `game`
local function after(id, delay, handler, scope)
    local game = games[id]
    if game == nil then
        return
    end

    local token = scope == 'round' and game.roundToken or nil
    SetTimeout(delay, function()
        if games[id] ~= game or game.state == 'ended' or token ~= nil and game.roundToken ~= token then
            return
        end
        handler()
    end)
end

---@param list integer[]
---@param index table<integer, integer>
---@param value integer
local function pushIndexed(list, index, value)
    local position = #list + 1
    list[position] = value
    index[value] = position
end

---@param list integer[]
---@param index table<integer, integer>
---@param value integer
local function removeIndexed(list, index, value)
    local position = index[value]
    if position == nil then
        return
    end

    local last = #list
    local moved = list[last]
    list[position] = moved
    index[moved] = position
    list[last] = nil
    index[value] = nil
end

---@param game Game
---@param player integer
---@param kind 'kill' | 'win'
local function pay(game, player, kind)
    local earned = game.earned[player]
    if earned == nil then
        earned = { xp = 0, money = 0 }
        game.earned[player] = earned
    end
    lib.hook.emit('game:reward', game.id, game.mode, player, kind, earned)
end

---@param game Game
---@param player integer
---@return table
local function statePayload(game, player)
    local teams
    if game.teams then
        teams = {}
        for id, team in pairs(game.teams) do
            local teamConfig
            for _, candidate in ipairs(game.mode.teams or {}) do
                if candidate.id == id then teamConfig = candidate end
            end
            teams[id] = { label = team.label, score = team.score, colour = teamConfig and teamConfig.hudColour, players = team.players }
        end
    end

    return {
        mode = game.mode.id,
        label = game.mode.label,
        state = game.state,
        round = game.round,
        rounds = game.mode.rounds and game.mode.rounds.count,
        timeLeft = game.roundEndsAt and math.max(game.roundEndsAt - GetGameTimer(), 0) or nil,
        team = game.playerTeam[player],
        teams = teams,
        scoreLimit = game.mode.scoreLimit,
        hud = game.mode.hud,
        firstPerson = game.mode.firstPerson,
        data = game.data,
        group = game.mode.group,
        noWeaponDamage = game.mode.noWeaponDamage,
        damageMultiplier = game.mode.damageMultiplier,
        friendlyFire = game.mode.friendlyFire,
        options = game.mode.options,
    }
end

---@param game Game
local function syncState(game)
    for i = 1, #game.players do
        local player = game.players[i]
        lib.emitClient(player, lib.CLIENT_EVENT.GAME_STATE, statePayload(game, player))
    end
end

return {
    games = games,
    playerToGame = playerToGame,
    toPlayer = toPlayer,
    getFromPlayer = getFromPlayer,
    hasPlayersInGames = hasPlayersInGames,
    getPlayers = getPlayers,
    getBucket = getBucket,
    getMode = getMode,
    emit = emit,
    after = after,
    pushIndexed = pushIndexed,
    removeIndexed = removeIndexed,
    pay = pay,
    syncState = syncState,
}
