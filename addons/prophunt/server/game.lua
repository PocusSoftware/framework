local games = core.game
local config = require('addons.prophunt.config.shared')
local serverConfig = require('addons.prophunt.config.server')

local PROPHUNT <const> = config.Prophunt
local SETTINGS <const> = serverConfig.Prophunt
local ROUNDS <const> = SETTINGS.rounds
local ROUND_END_DELAY <const> = SETTINGS.roundEndDelay * 1000
local AUTO_TAUNT_INTERVAL <const> = SETTINGS.autoTauntInterval * 1000
local AUTO_TAUNT_TICK <const> = 1000
local TAUNTS <const> = PROPHUNT.taunts

---@alias ProphuntSide 'hunters' | 'props'

---@class ProphuntDisguise
---@field model integer index into `Prophunt.models`
---@field variation integer texture variation, 0 is the model's own
---@field placed boolean standing frozen on the ground, the ped hangs on it
---@field heading number world heading while placed

---@class ProphuntGame
---@field round integer 0 in the lobby
---@field hiding boolean the hunters wait blind
---@field hideEndsAt integer? game timer when the hunters are let go
---@field hideStartedAt integer game timer when the hunters were let go, auto taunts count from it
---@field endsAt integer? game timer when the round's time runs out
---@field allFound boolean every prop was found this round, the hunters win it
---@field found table<integer, boolean> props found this round
---@field disguises table<integer, ProphuntDisguise>
---@field picked table<integer, integer> game timer of a prop's last disguise change
---@field placedAt table<integer, integer> game timer of a prop's last placing change
---@field shot table<integer, integer> game timer of a hunter's last hit
---@field taunted table<integer, integer> game timer of a prop's last taunt
---@field tauntSounds table<integer, integer> index into `Prophunt.taunts` a prop last taunted with
---@field wins table<integer, integer> rounds won per player

---@type table<integer, ProphuntGame>
local prophuntGames = {}

---@param player integer
---@return ProphuntSide?
local function sideOf(player)
    return games.getTeam(player) --[[@as ProphuntSide?]]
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
    local prophunt = prophuntGames[gameId]
    if prophunt == nil then
        return
    end

    local now = GetGameTimer()
    local sides, props, found, wins = {}, {}, {}, {}
    for _, player in ipairs(games.getPlayers(gameId) or {}) do
        local key = tostring(player)
        sides[key] = sideOf(player)
        found[key] = prophunt.found[player]
        wins[key] = prophunt.wins[player] or 0

        props[key] = prophunt.disguises[player]
    end

    emitAll(gameId, lib.CLIENT_EVENT.PROPHUNT_STATE, {
        running = prophunt.round > 0,
        hiding = prophunt.hiding,
        round = prophunt.round,
        rounds = ROUNDS,
        hideLeft = prophunt.hiding and prophunt.hideEndsAt and math.max(prophunt.hideEndsAt - now, 0) or nil,
        timeLeft = prophunt.endsAt and math.max(prophunt.endsAt - now, 0) or nil,
        sides = sides,
        props = props,
        found = found,
        wins = wins,
    })
end

---@param prophunt ProphuntGame
local function removeDisguises(prophunt)
    table.wipe(prophunt.disguises)
end

---@param gameId integer
---@return integer[]
local function hiddenProps(gameId)
    local prophunt = prophuntGames[gameId]
    local list = {}
    for _, player in ipairs(games.getTeamPlayers(gameId, 'props') or {}) do
        if not prophunt.found[player] then
            list[#list + 1] = player
        end
    end
    return list
end

---@param gameId integer
local function checkAllFound(gameId)
    local prophunt = prophuntGames[gameId]
    if prophunt == nil or prophunt.round == 0 or prophunt.allFound or #hiddenProps(gameId) > 0 then
        return
    end

    prophunt.allFound = true
    local round = prophunt.round
    broadcastState(gameId)

    SetTimeout(ROUND_END_DELAY, function()
        if prophuntGames[gameId] == prophunt and prophunt.round == round then
            games.endRound(gameId)
        end
    end)
end

---@param gameId integer
local function finish(gameId)
    local prophunt = prophuntGames[gameId]
    local best, winners = 0, {}
    for player, wins in pairs(prophunt.wins) do
        if wins > best then
            best, winners = wins, { player }
        elseif wins == best and best > 0 then
            winners[#winners + 1] = player
        end
    end

    local draw = #winners ~= 1
    local isWinner = {}
    for i = 1, #winners do
        isWinner[winners[i]] = true
    end

    games.endGame(gameId, {
        winners = not draw and winners or nil,
        draw = draw,
        positions = games.positionsFrom(prophunt.wins),
        notify = function(player)
            if draw then
                return { title = lib.locale('prophunt.draw_title'), description = lib.locale('prophunt.draw'), type = 'info' }
            end
            if isWinner[player] then
                return { title = lib.locale('prophunt.won_title'), description = lib.locale('prophunt.won', best), type = 'success' }
            end
            return { title = lib.locale('prophunt.lost_title'), description = lib.locale('prophunt.lost', GetPlayerName(tostring(winners[1]))), type = 'error' }
        end,
    })
end

---@param src integer
---@return integer? gameId, ProphuntGame?
local function hiddenPropGame(src)
    local gameId = games.getFromPlayer(src)
    local prophunt = gameId and prophuntGames[gameId]
    if not prophunt or sideOf(src) ~= 'props' or prophunt.found[src] then
        return nil, nil
    end
    return gameId, prophunt
end

---@param gameId integer
---@param prophunt ProphuntGame
---@param player integer
---@param sound integer index into `Prophunt.taunts`
local function taunt(gameId, prophunt, player, sound)
    prophunt.taunted[player] = GetGameTimer()
    prophunt.tauntSounds[player] = sound
    emitAll(gameId, lib.CLIENT_EVENT.PROPHUNT_TAUNTED, { player = player, sound = sound })
end

---@param gameId integer
---@param prophunt ProphuntGame
---@param round integer
local function autoTaunt(gameId, prophunt, round)
    if prophuntGames[gameId] ~= prophunt or prophunt.round ~= round or prophunt.allFound then
        return
    end

    local now = GetGameTimer()
    for _, player in ipairs(hiddenProps(gameId)) do
        if prophunt.disguises[player] and now - (prophunt.taunted[player] or prophunt.hideStartedAt) >= AUTO_TAUNT_INTERVAL then
            taunt(gameId, prophunt, player, prophunt.tauntSounds[player] or math.random(#TAUNTS))
        end
    end
    SetTimeout(AUTO_TAUNT_TICK, function()
        autoTaunt(gameId, prophunt, round)
    end)
end

return {
    games = prophuntGames,
    sideOf = sideOf,
    emitAll = emitAll,
    broadcastState = broadcastState,
    removeDisguises = removeDisguises,
    checkAllFound = checkAllFound,
    finish = finish,
    hiddenPropGame = hiddenPropGame,
    taunt = taunt,
    autoTaunt = autoTaunt,
}
