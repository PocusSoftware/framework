local modes = require('server.gamemodes.modes')
local games = require('server.gamemodes.games')
local config = require('shared.config')
local serverConfig = require('server.config')

local PROPHUNT <const> = config.Prophunt
local SETTINGS <const> = serverConfig.Prophunt
local MODELS <const> = PROPHUNT.models
local ROUNDS <const> = SETTINGS.rounds
local HIDE_TIME <const> = SETTINGS.hideTime * 1000
local SEEK_TIME <const> = SETTINGS.seekTime * 1000
local ROUND_END_DELAY <const> = SETTINGS.roundEndDelay * 1000
local RESPAWN_DELAY <const> = SETTINGS.respawnDelay * 1000
local HIT_DAMAGE <const> = SETTINGS.hitDamage
local PICK_COOLDOWN <const> = 500
local ORPHAN_KEEP_ENTITY <const> = 2

---@alias ProphuntSide 'hunters' | 'props'

---@class ProphuntDisguise
---@field entity integer server created object, attached to the prop's ped by their client
---@field model integer index into `Prophunt.models`

---@class ProphuntGame
---@field round integer 0 in the lobby
---@field hiding boolean the hunters wait blind
---@field hideEndsAt integer? game timer when the hunters are let go
---@field endsAt integer? game timer when the round's time runs out
---@field allFound boolean every prop was found this round, the hunters win it
---@field found table<integer, boolean> props found this round
---@field disguises table<integer, ProphuntDisguise>
---@field picked table<integer, integer> game timer of a prop's last disguise change
---@field wins table<integer, integer> rounds won per player

---@type table<integer, ProphuntGame>
local prophuntGames = {}
---@type table<integer, integer> disguise net id -> prop
local disguiseOwners = {}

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

        local disguise = prophunt.disguises[player]
        if disguise and DoesEntityExist(disguise.entity) then
            props[key] = NetworkGetNetworkIdFromEntity(disguise.entity)
        end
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
---@param player integer
local function removeDisguise(prophunt, player)
    local disguise = prophunt.disguises[player]
    if disguise == nil then
        return
    end

    prophunt.disguises[player] = nil
    if DoesEntityExist(disguise.entity) then
        disguiseOwners[NetworkGetNetworkIdFromEntity(disguise.entity)] = nil
        DeleteEntity(disguise.entity)
    end
end

---@param prophunt ProphuntGame
local function removeDisguises(prophunt)
    for player in pairs(prophunt.disguises) do
        removeDisguise(prophunt, player)
    end
end

--- Creates the disguise object at the prop's feet. Their client attaches it to their ped, an
--- object is all the server can create with `sv_entityLockdown`.
---@param gameId integer
---@param player integer
---@param model integer index into `Prophunt.models`
local function createDisguise(gameId, player, model)
    local prophunt = prophuntGames[gameId]
    local ped = GetPlayerPed(tostring(player))
    if prophunt == nil or ped == 0 then
        return
    end

    removeDisguise(prophunt, player)

    local position = GetEntityCoords(ped)
    local entity = CreateObjectNoOffset(joaat(MODELS[model]) & 0xFFFFFFFF, position.x, position.y, position.z - 1.0, true, true, false)
    local timeout = GetGameTimer() + 3000
    while not DoesEntityExist(entity) and GetGameTimer() < timeout do
        Wait(0)
    end

    if not DoesEntityExist(entity) then
        print(('prophunt: failed to create disguise %s for player %s'):format(MODELS[model], player))
        return
    end
    -- The prop may have been found or left while the object was being created.
    if prophuntGames[gameId] ~= prophunt or sideOf(player) ~= 'props' or prophunt.found[player] then
        DeleteEntity(entity)
        return
    end

    SetEntityOrphanMode(entity, ORPHAN_KEEP_ENTITY)
    SetEntityRoutingBucket(entity, games.getBucket(gameId) --[[@as integer]])
    prophunt.disguises[player] = { entity = entity, model = model }
    disguiseOwners[NetworkGetNetworkIdFromEntity(entity)] = player
    broadcastState(gameId)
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

--- A prop changes into another model of the list, while not found yet.
lib.onServer(lib.SERVER_EVENT.PROPHUNT_PROP_PICKED, function(src, payload)
    local gameId = games.getFromPlayer(src)
    local prophunt = gameId and prophuntGames[gameId]
    local index = payload.index
    if not prophunt or MODELS[index] == nil then
        return
    end
    if sideOf(src) ~= 'props' or prophunt.found[src] or prophunt.disguises[src]?.model == index then
        return
    end

    local now = GetGameTimer()
    if now - (prophunt.picked[src] or 0) < PICK_COOLDOWN then
        return
    end
    prophunt.picked[src] = now

    createDisguise(gameId --[[@as integer]], src, index)
end)

--- Props get their first disguise once they stand at their spawn.
lib.onServer(lib.SERVER_EVENT.PLAYER_SPAWNED, function(src)
    local gameId = games.getFromPlayer(src)
    local prophunt = gameId and prophuntGames[gameId]
    if not prophunt or sideOf(src) ~= 'props' or prophunt.found[src] or prophunt.disguises[src] then
        return
    end

    createDisguise(gameId --[[@as integer]], src, math.random(#MODELS))
end)

--- Bullets land on the disguise object, not on a player, so the hit is passed on to the prop.
--- Hunters can not hurt anyone while they wait blind or in the lobby.
AddEventHandler('weaponDamageEvent', function(attacker, data)
    local gameId = games.getFromPlayer(attacker)
    local prophunt = gameId and prophuntGames[gameId]
    if not prophunt then
        return
    end

    if prophunt.round == 0 or prophunt.hiding or prophunt.allFound or sideOf(attacker) ~= 'hunters' then
        CancelEvent()
        return
    end

    local netId = data.hitGlobalIds?[1]
    local prop = netId and disguiseOwners[netId]
    if prop == nil then
        return
    end

    CancelEvent()
    if games.getFromPlayer(prop) ~= gameId or prophunt.found[prop] then
        return
    end

    games.creditDeath(prop, attacker)
    lib.emitClient(prop, lib.CLIENT_EVENT.DAMAGE_TAKEN, { damage = data.weaponDamage and data.weaponDamage > 0 and math.floor(data.weaponDamage) or HIT_DAMAGE })
end)

modes.register({
    id = 'prophunt',
    label = 'Prop Hunt',
    requiredPlayers = 2,
    maxPlayers = 12,
    joinPolicy = 'lobby',
    lobby = true,
    onDeath = 'none',
    hud = false, -- draws its own timer bars, team scores mean nothing once the sides swap
    group = 'prophunt',
    rewards = serverConfig.Rewards.prophunt,
    rounds = { count = ROUNDS, duration = HIDE_TIME + SEEK_TIME },
    teams = {
        { id = 'hunters', label = PROPHUNT.teams.hunters.label, hudColour = PROPHUNT.teams.hunters.hudColour, spawnPoints = { PROPHUNT.hunterSpawn } },
        { id = 'props', label = PROPHUNT.teams.props.label, hudColour = PROPHUNT.teams.props.hudColour, spawnPoints = { PROPHUNT.propSpawn } },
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
                allFound = false,
                found = {},
                disguises = {},
                picked = {},
                wins = {},
            }
        end,

        -- Lobby disguises hang on the lobby peds, round 1 spawns new ones.
        gameStarted = function(gameId)
            removeDisguises(prophuntGames[gameId])
            broadcastState(gameId)
        end,

        gameEnded = function(gameId)
            local prophunt = prophuntGames[gameId]
            if prophunt then
                removeDisguises(prophunt)
            end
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

            removeDisguise(prophunt, player)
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
            prophunt.endsAt = now + HIDE_TIME + SEEK_TIME
            broadcastState(gameId)

            SetTimeout(HIDE_TIME, function()
                if prophuntGames[gameId] == prophunt and prophunt.round == round then
                    prophunt.hiding = false
                    broadcastState(gameId)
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
                removeDisguise(prophunt, player)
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
