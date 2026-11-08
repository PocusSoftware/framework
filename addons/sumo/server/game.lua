local games = core.game
local config = require('addons.sumo.config.shared')
local serverConfig = require('addons.sumo.config.server')

local SUMO <const> = config.Sumo
local SETTINGS <const> = serverConfig.Sumo
local COLORS <const> = SUMO.colors
local SUDDEN_DEATH <const> = SUMO.suddenDeath
local ROUNDS <const> = SETTINGS.rounds
local WINS_NEEDED <const> = ROUNDS // 2 + 1
local ROUND_DURATION <const> = SETTINGS.roundDuration * 1000
local ROUND_END_DELAY <const> = SETTINGS.roundEndDelay * 1000
local ZONE_DURATION <const> = (SUDDEN_DEATH.shrinkTime + SETTINGS.overtime) * 1000
local FALL_HEIGHT <const> = SUMO.center.z - SUMO.fallDepth

---@class SumoPlayer
---@field color integer index into `Sumo.colors`
---@field alive boolean still on the platform this round
---@field ready boolean in their car, set once their spawn is confirmed
---@field wins integer

---@class SumoGame
---@field running boolean a round is being played
---@field round integer 0 in the lobby
---@field roundToken integer
---@field players table<integer, SumoPlayer>
---@field zoneStartedAt integer? set while sudden death runs
---@field endsAt integer? game timer when the round's time runs out

---@type table<integer, SumoGame>
local sumoGames = {}

---@param sumo SumoGame
---@return number? radius of the sudden death dome
local function zoneRadius(sumo)
    if sumo.zoneStartedAt == nil then return nil end

    local progress = math.min((GetGameTimer() - sumo.zoneStartedAt) / (SUDDEN_DEATH.shrinkTime * 1000), 1.0)
    return SUDDEN_DEATH.startRadius + (SUDDEN_DEATH.endRadius - SUDDEN_DEATH.startRadius) * progress
end

---@param gameId integer
---@param event string
---@param payload table
local function emitAll(gameId, event, payload)
    local players = games.getPlayers(gameId) or {}
    for i = 1, #players do
        lib.emitClient(players[i], event, payload)
    end
end

---@param gameId integer
local function broadcastState(gameId)
    local sumo = sumoGames[gameId]
    if sumo == nil then
        return
    end

    local players, alive, wins = {}, {}, {}
    for player, data in pairs(sumo.players) do
        local key = tostring(player)
        players[key] = data.color
        alive[key] = data.alive
        wins[key] = data.wins
    end

    emitAll(gameId, lib.CLIENT_EVENT.SUMO_STATE, {
        running = sumo.running,
        round = sumo.round,
        rounds = ROUNDS,
        players = players,
        alive = alive,
        wins = wins,
        zoneElapsed = sumo.zoneStartedAt and GetGameTimer() - sumo.zoneStartedAt,
        timeLeft = sumo.endsAt and not sumo.zoneStartedAt and math.max(sumo.endsAt - GetGameTimer(), 0) or nil,
    })
end

---@param sumo SumoGame
---@return integer
local function freeColor(sumo)
    local used = {}
    for _, data in pairs(sumo.players) do
        used[data.color] = true
    end

    for i = 1, #COLORS do
        if not used[i] then
            return i
        end
    end
    return 1
end

---@param sumo SumoGame
---@return integer[]
local function alivePlayers(sumo)
    local list = {}
    for player, data in pairs(sumo.players) do
        if data.alive then
            list[#list + 1] = player
        end
    end
    return list
end

---@param gameId integer
local function finish(gameId)
    local sumo = sumoGames[gameId]
    sumo.running = false

    local best, winners = 0, {}
    for player, data in pairs(sumo.players) do
        if data.wins > best then
            best, winners = data.wins, { player }
        elseif data.wins == best and best > 0 then
            winners[#winners + 1] = player
        end
    end

    local isWinner, scores = {}, {}
    for i = 1, #winners do
        isWinner[winners[i]] = true
    end
    for player, data in pairs(sumo.players) do
        scores[player] = data.wins
    end

    games.endGame(gameId, {
        winners = #winners > 0 and winners or nil,
        draw = #winners == 0,
        positions = games.positionsFrom(scores),
        notify = function(player)
            if isWinner[player] then
                return { title = lib.locale('sumo.won_title'), description = lib.locale('sumo.won'), type = 'success' }
            end
            if #winners > 0 then
                return { title = lib.locale('sumo.lost_title'), description = lib.locale('sumo.lost', GetPlayerName(tostring(winners[1]))), type = 'error' }
            end
            return { title = lib.locale('sumo.lost_title'), description = lib.locale('sumo.draw'), type = 'info' }
        end,
    })
end

local startRound

---@param gameId integer
---@param winner integer?
local function endRound(gameId, winner)
    local sumo = sumoGames[gameId]
    if sumo == nil or not sumo.running then
        return
    end

    sumo.running = false
    sumo.roundToken += 1
    sumo.zoneStartedAt, sumo.endsAt = nil, nil

    local data = winner and sumo.players[winner]
    if data then
        data.wins += 1
    end

    if (data and data.wins >= WINS_NEEDED) or sumo.round >= ROUNDS then
        finish(gameId)
        return
    end

    emitAll(gameId, lib.CLIENT_EVENT.SUMO_ROUND_ENDED, { winner = winner })
    broadcastState(gameId)

    SetTimeout(ROUND_END_DELAY, function()
        if sumoGames[gameId] == sumo then
            startRound(gameId)
        end
    end)
end

---@param gameId integer
local function checkRoundOver(gameId)
    local sumo = sumoGames[gameId]
    if sumo == nil or not sumo.running then
        return
    end

    local left = alivePlayers(sumo)
    if #left <= 1 then
        endRound(gameId, left[1])
    end
end

---@param gameId integer
---@param player integer
local function eliminate(gameId, player)
    local sumo = sumoGames[gameId]
    local data = sumo and sumo.players[player]
    if data == nil or not data.alive then
        return
    end

    data.alive, data.ready = false, false
    broadcastState(gameId)
    checkRoundOver(gameId)
end

---@param gameId integer
---@param token integer
local function timeUp(gameId, token)
    local sumo = sumoGames[gameId]
    if sumo == nil or not sumo.running or sumo.roundToken ~= token then
        return
    end

    sumo.zoneStartedAt = GetGameTimer()
    broadcastState(gameId)

    SetTimeout(ZONE_DURATION, function()
        if sumoGames[gameId] == sumo and sumo.roundToken == token then
            endRound(gameId, nil)
        end
    end)
end

---@param gameId integer
function startRound(gameId)
    local sumo = sumoGames[gameId]
    sumo.round += 1
    sumo.roundToken += 1
    sumo.running = true
    sumo.zoneStartedAt = nil
    sumo.endsAt = ROUND_DURATION > 0 and GetGameTimer() + ROUND_DURATION or nil

    for player, data in pairs(sumo.players) do
        data.alive, data.ready = true, false
        games.respawn(gameId, player)
    end
    broadcastState(gameId)

    if ROUND_DURATION > 0 then
        local token = sumo.roundToken
        SetTimeout(ROUND_DURATION, function()
            timeUp(gameId, token)
        end)
    end
end

---@param sumo SumoGame
---@param player integer
---@return boolean
local function isOut(sumo, player)
    local ped = GetPlayerPed(tostring(player))
    if ped == 0 then return false end

    local position = GetEntityCoords(ped)
    if position.z < FALL_HEIGHT then
        return true
    end

    local radius = zoneRadius(sumo)
    return radius ~= nil and #(position.xy - SUMO.center.xy) > radius
end

---@param gameId integer
---@param sumo SumoGame
local function tick(gameId, sumo)
    for player, data in pairs(sumo.players) do
        if data.ready and isOut(sumo, player) then
            if sumo.running then
                eliminate(gameId, player)
            elseif sumo.round == 0 then
                data.ready = false
                games.respawn(gameId, player)
            end
        end
    end
end

return {
    games = sumoGames,
    broadcastState = broadcastState,
    freeColor = freeColor,
    checkRoundOver = checkRoundOver,
    eliminate = eliminate,
    startRound = startRound,
    tick = tick,
}
