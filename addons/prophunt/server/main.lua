local modes = lib.gamemode
local games = lib.game
local config = require('addons.prophunt.shared.config')
local serverConfig = require('addons.prophunt.server.config')

local PROPHUNT <const> = config.Prophunt
local SETTINGS <const> = serverConfig.Prophunt
local MODELS <const> = PROPHUNT.models
local ROUNDS <const> = SETTINGS.rounds
local HIDE_TIME <const> = SETTINGS.hideTime * 1000
local SEEK_TIME <const> = SETTINGS.seekTime * 1000
local ROUND_END_DELAY <const> = SETTINGS.roundEndDelay * 1000
local RESPAWN_DELAY <const> = SETTINGS.respawnDelay * 1000
local HIT_DAMAGE <const> = SETTINGS.hitDamage
local SHOT_RANGE <const> = SETTINGS.shotRange
local SHOT_INTERVAL <const> = SETTINGS.shotInterval
local TAUNT_COOLDOWN <const> = SETTINGS.tauntCooldown * 1000
local AUTO_TAUNT_INTERVAL <const> = SETTINGS.autoTauntInterval * 1000
local AUTO_TAUNT_TICK <const> = 1000
local VARIATIONS <const> = PROPHUNT.variations
local TAUNTS <const> = PROPHUNT.taunts
local PICK_COOLDOWN <const> = 250
local PLACE_COOLDOWN <const> = 30

---@alias ProphuntSide 'hunters' | 'props'

--- Every client builds the disguise itself from this, a local object on the prop's ped.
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

--- Ends the round a moment after the last prop was found, so everyone sees it happen.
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

--- The most round wins takes the match, a tie is a draw.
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

--- A prop changes into another model of the list or another variation, while not found yet.
lib.onServer(lib.SERVER_EVENT.PROPHUNT_PROP_PICKED, function(src, payload)
    local gameId, prophunt = hiddenPropGame(src)
    local index, variation = payload.index, payload.variation
    if not prophunt or MODELS[index] == nil or variation < 0 or variation >= VARIATIONS then
        return
    end

    local now = GetGameTimer()
    if now - (prophunt.picked[src] or 0) < PICK_COOLDOWN then
        return
    end
    prophunt.picked[src] = now

    -- A new look is carried again, placing it is a new choice.
    prophunt.disguises[src] = { model = index, variation = variation, placed = false, heading = 0.0 }
    broadcastState(gameId --[[@as integer]])
end)

--- A prop stands still as a placed object, turns it, or walks on.
lib.onServer(lib.SERVER_EVENT.PROPHUNT_PLACED, function(src, payload)
    local gameId, prophunt = hiddenPropGame(src)
    local disguise = prophunt and prophunt.disguises[src]
    local heading = payload.heading
    -- NaN and huge values would reach every client.
    if not prophunt or not disguise or heading ~= heading or math.abs(heading) > 3600.0 then
        return
    end

    local now = GetGameTimer()
    if now - (prophunt.placedAt[src] or 0) < PLACE_COOLDOWN then
        return
    end
    prophunt.placedAt[src] = now

    disguise.placed = payload.placed
    disguise.heading = heading % 360.0
    broadcastState(gameId --[[@as integer]])
end)

--- Plays a taunt sound at the prop for everyone in the game.
---@param gameId integer
---@param prophunt ProphuntGame
---@param player integer
---@param sound integer index into `Prophunt.taunts`
local function taunt(gameId, prophunt, player, sound)
    prophunt.taunted[player] = GetGameTimer()
    prophunt.tauntSounds[player] = sound
    emitAll(gameId, lib.CLIENT_EVENT.PROPHUNT_TAUNTED, { player = player, sound = sound })
end

lib.onServer(lib.SERVER_EVENT.PROPHUNT_TAUNT, function(src, payload)
    local gameId, prophunt = hiddenPropGame(src)
    if not prophunt or TAUNTS[payload.sound] == nil then
        return
    end

    if GetGameTimer() - (prophunt.taunted[src] or -TAUNT_COOLDOWN) < TAUNT_COOLDOWN then
        return
    end
    taunt(gameId --[[@as integer]], prophunt, src, payload.sound)
end)

--- Every hidden prop that stayed quiet for the interval taunts on its own, so hiding
--- without a sound is no safe strategy. Runs until the round it was started for is over.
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

--- A hunter's client saw their shot hit a disguise. Disguises are local objects the game
--- reports no damage for, so the server checks what it can and deals the hit.
lib.onServer(lib.SERVER_EVENT.PROPHUNT_SHOT, function(src, payload)
    local gameId = games.getFromPlayer(src)
    if not gameId then return end
    local prophunt = prophuntGames[gameId]
    local target = payload.target
    if not prophunt or prophunt.round == 0 or prophunt.hiding or prophunt.allFound or sideOf(src) ~= 'hunters' then
        return
    end
    if games.getFromPlayer(target) ~= gameId or sideOf(target) ~= 'props' or prophunt.found[target] or not prophunt.disguises[target] then
        return
    end

    local now = GetGameTimer()
    if now - (prophunt.shot[src] or 0) < SHOT_INTERVAL then
        return
    end

    local hunterPed, propPed = GetPlayerPed(tostring(src)), GetPlayerPed(tostring(target))
    if hunterPed == 0 or propPed == 0 or GetEntityHealth(hunterPed) <= 0 then
        return
    end
    if #(GetEntityCoords(hunterPed) - GetEntityCoords(propPed)) > SHOT_RANGE then
        return
    end
    prophunt.shot[src] = now

    games.creditDeath(target, src)
    lib.emitClient(target, lib.CLIENT_EVENT.DAMAGE_TAKEN, { damage = HIT_DAMAGE })
    emitAll(gameId, lib.CLIENT_EVENT.PROPHUNT_HIT, { target = target, hunter = src })
end)

--- Props get their first disguise once they stand at their spawn.
lib.onServer(lib.SERVER_EVENT.PLAYER_SPAWNED, function(src)
    local gameId, prophunt = hiddenPropGame(src)
    if not prophunt or prophunt.disguises[src] then
        return
    end

    prophunt.disguises[src] = { model = math.random(#MODELS), variation = 0, placed = false, heading = 0.0 }
    broadcastState(gameId --[[@as integer]])
end)

--- Weapons deal no damage of their own in Prop Hunt (`noWeaponDamage`), every hit on a prop
--- comes through `PROPHUNT_SHOT`. Cancelling is safe, no screen showed the hit.
AddEventHandler('weaponDamageEvent', function(attacker)
    local gameId = games.getFromPlayer(attacker)
    if gameId and prophuntGames[gameId] then
        CancelEvent()
    end
end)

modes.register({
    id = 'prophunt',
    label = lib.locale('prophunt.label'),
    requiredPlayers = 2,
    maxPlayers = 12,
    joinPolicy = 'lobby',
    lobby = true,
    onDeath = 'none',
    hud = false, -- draws its own timer bars, team scores mean nothing once the sides swap
    noWeaponDamage = true,
    group = 'prophunt',
    rewards = serverConfig.Rewards.prophunt,
    options = { overheadIds = false, music = 'KILL_LIST_START_MUSIC' },
    rounds = { count = ROUNDS, duration = SEEK_TIME > 0 and HIDE_TIME + SEEK_TIME or 0 },
    teams = {
        { id = 'hunters', label = lib.locale('prophunt.teams.hunters'), hudColour = PROPHUNT.teams.hunters.hudColour, spawnPoints = { PROPHUNT.hunterSpawn } },
        { id = 'props', label = lib.locale('prophunt.teams.props'), hudColour = PROPHUNT.teams.props.hudColour, spawnPoints = { PROPHUNT.propSpawn } },
    },
    loadout = function(_, player)
        return sideOf(player) == 'hunters' and PROPHUNT.hunterLoadout or nil
    end,
    spawnOptions = function(gameId, player)
        if sideOf(player) ~= 'props' then
            return nil
        end
        -- Found props watch the rest of the round as ghosts.
        if prophuntGames[gameId]?.found[player] then
            return { invincible = true }
        end
        return { health = PROPHUNT.propHealth }
    end,
    scoreboard = function(gameId, player)
        local wins = prophuntGames[gameId]?.wins[player]
        if wins == nil then return nil end
        local team = PROPHUNT.teams[sideOf(player) or 'props']
        return { text = lib.locale('prophunt.hud_wins', wins), colour = team.hudColour }
    end,
    events = {
        gameCreated = function(gameId)
            prophuntGames[gameId] = {
                round = 0,
                hiding = false,
                hideStartedAt = 0,
                allFound = false,
                found = {},
                disguises = {},
                picked = {},
                placedAt = {},
                shot = {},
                taunted = {},
                tauntSounds = {},
                wins = {},
            }
        end,

        gameEnded = function(gameId)
            prophuntGames[gameId] = nil
        end,

        playerJoined = function(gameId, player)
            prophuntGames[gameId].wins[player] = 0
            broadcastState(gameId)
        end,

        playerLeft = function(gameId, player)
            local prophunt = prophuntGames[gameId]
            if prophunt == nil then
                return
            end

            prophunt.disguises[player] = nil
            prophunt.wins[player] = nil
            prophunt.found[player] = nil
            lib.emitClient(player, lib.CLIENT_EVENT.PROPHUNT_STATE, {})

            local hunters = games.getTeamPlayers(gameId, 'hunters') or {}
            local props = games.getTeamPlayers(gameId, 'props') or {}
            if prophunt.round > 0 and (#hunters == 0 or #props == 0) then
                games.endGame(gameId, {
                    notify = { title = lib.locale('prophunt.match_ended_title'), description = lib.locale('prophunt.match_ended'), type = 'error' },
                })
                return
            end

            broadcastState(gameId)
            checkAllFound(gameId)
        end,

        roundStarted = function(gameId, round)
            local prophunt = prophuntGames[gameId]
            local now = GetGameTimer()
            prophunt.round = round
            prophunt.hiding = true
            prophunt.allFound = false
            prophunt.hideEndsAt = now + HIDE_TIME
            prophunt.endsAt = SEEK_TIME > 0 and now + HIDE_TIME + SEEK_TIME or nil
            broadcastState(gameId)

            SetTimeout(HIDE_TIME, function()
                if prophuntGames[gameId] == prophunt and prophunt.round == round then
                    prophunt.hiding = false
                    prophunt.hideStartedAt = GetGameTimer()
                    table.wipe(prophunt.taunted)
                    broadcastState(gameId)
                    autoTaunt(gameId, prophunt, round)
                end
            end)
        end,

        -- Counts the round, then swaps the sides before the next round spawns everyone.
        roundEnded = function(gameId)
            local prophunt = prophuntGames[gameId]
            local winners = prophunt.allFound and 'hunters' or 'props'
            for _, player in ipairs(games.getTeamPlayers(gameId, winners) or {}) do
                prophunt.wins[player] = (prophunt.wins[player] or 0) + 1
            end

            removeDisguises(prophunt)
            table.wipe(prophunt.found)
            prophunt.hiding, prophunt.hideEndsAt, prophunt.endsAt = false, nil, nil

            if prophunt.round < ROUNDS then
                local players = games.getPlayers(gameId) or {}
                for i = 1, #players do
                    local player = players[i]
                    games.setTeam(player, sideOf(player) == 'hunters' and 'props' or 'hunters')
                end
            end
            broadcastState(gameId)
        end,

        matchEnded = function(gameId)
            finish(gameId)
        end,

        playerDied = function(gameId, player)
            local prophunt = prophuntGames[gameId]
            if prophunt == nil then
                return
            end

            if prophunt.round > 0 and sideOf(player) == 'props' and not prophunt.found[player] then
                prophunt.found[player] = true
                prophunt.disguises[player] = nil
                broadcastState(gameId)
                checkAllFound(gameId)
            end

            local round = prophunt.round
            SetTimeout(RESPAWN_DELAY, function()
                -- Also once all are found, so nobody is sent to the safezone before the next round.
                if prophuntGames[gameId] == prophunt and prophunt.round == round then
                    games.respawn(gameId, player)
                end
            end)
        end,
    },
})
