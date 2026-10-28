local modes = require('server.gamemodes.modes')
local games = require('server.gamemodes.games')
local config = require('shared.config')
local serverConfig = require('server.config')

local TRON <const> = config.Tron
local SETTINGS <const> = serverConfig.Tron
local COLORS <const> = TRON.colors
local TICK_INTERVAL <const> = SETTINGS.tickInterval
local CRASH_RADIUS <const> = SETTINGS.crashRadius
local OWN_TRAIL_GRACE <const> = SETTINGS.ownTrailGrace
local CRASH_TIMEOUT <const> = SETTINGS.crashTimeout * 1000
local ROUND_END_DELAY <const> = SETTINGS.roundEndDelay * 1000
local TRAIL_POINTS <const> = TRON.trailPoints
local POINT_DISTANCE <const> = TRON.trailPointDistance
local TRAIL_HEIGHT <const> = TRON.trailHeight

--- Start positions in a row across the platform, facing the arena heading. They fill from the
--- centre outwards (0, +1, -1, +2, ...), so small games start in the middle.
---@return vector4[]
local function startPositions()
    local center = TRON.center
    local heading = math.rad(center.w)
    local right = vec3(math.cos(heading), math.sin(heading), 0.0)

    local positions = {}
    for i = 1, #COLORS do
        local step = i // 2
        local offset = (i % 2 == 0 and step or -step) * TRON.spacing
        local point = center.xyz + right * offset
        positions[i] = vec4(point.x, point.y, point.z, center.w)
    end
    return positions
end

---@class TronRider
---@field color integer index into `Tron.colors`
---@field alive boolean
---@field crashed boolean
---@field trail vector3[]

---@class TronGame
---@field round integer?
---@field riders table<integer, TronRider>
---@field wins table<integer, integer>
---@field roundOver boolean

---@type table<integer, TronGame>
local tronGames = {}

---@param gameId integer
local function broadcastState(gameId)
    local tron = tronGames[gameId]
    local players = games.getPlayers(gameId)
    if tron == nil or players == nil then
        return
    end

    local riders = {}
    for player, rider in pairs(tron.riders) do
        if rider.alive then
            riders[tostring(player)] = rider.color
        end
    end

    for i = 1, #players do
        lib.emitClient(players[i], lib.CLIENT_EVENT.TRON_STATE, { round = tron.round, riders = riders })
    end
end

--- The lowest colour no rider of the game has yet.
---@param tron TronGame
---@return integer
local function freeColor(tron)
    local used = {}
    for _, rider in pairs(tron.riders) do
        used[rider.color] = true
    end

    for i = 1, #COLORS do
        if not used[i] then
            return i
        end
    end
    return 1
end

---@param a vector3
---@param b vector3
---@param c vector3
---@param d vector3
---@return boolean
local function segmentsCross(a, b, c, d)
    local function side(p, q, r)
        return (q.x - p.x) * (r.y - p.y) - (q.y - p.y) * (r.x - p.x)
    end

    local d1, d2 = side(c, d, a), side(c, d, b)
    local d3, d4 = side(a, b, c), side(a, b, d)
    return (d1 > 0) ~= (d2 > 0) and (d3 > 0) ~= (d4 > 0)
end

---@param p vector3
---@param a vector3
---@param b vector3
---@return number
local function distanceToSegment(p, a, b)
    local ab = (b - a).xy
    local lengthSq = ab.x * ab.x + ab.y * ab.y
    local t = lengthSq > 0 and math.max(0, math.min(1, ((p - a).xy.x * ab.x + (p - a).xy.y * ab.y) / lengthSq)) or 0
    return #((a.xy + ab * t) - p.xy)
end

--- Whether moving from `from` to `to` touches the wall between `a` and `b`.
---@param from vector3
---@param to vector3
---@param a vector3
---@param b vector3
---@return boolean
local function hitsWall(from, to, a, b)
    local bottom = math.min(a.z, b.z) - 1.0
    local top = math.max(a.z, b.z) + TRAIL_HEIGHT
    if to.z < bottom or to.z > top then
        return false
    end

    return segmentsCross(from, to, a, b) or distanceToSegment(to, a, b) < CRASH_RADIUS
end

--- The player whose trail the move from `from` to `to` hits, if any.
---@param tron TronGame
---@param player integer
---@param from vector3
---@param to vector3
---@return integer?
local function findHitTrail(tron, player, from, to)
    for owner, rider in pairs(tron.riders) do
        local trail = rider.trail
        local last = owner == player and #trail - OWN_TRAIL_GRACE or #trail
        for i = 2, last do
            if hitsWall(from, to, trail[i - 1], trail[i]) then
                return owner
            end
        end
    end
end

local takeOut

---@param gameId integer
---@param player integer
---@param owner integer
local function crash(gameId, player, owner)
    local rider = tronGames[gameId].riders[player]
    rider.crashed = true

    if owner ~= player then
        games.creditDeath(player, owner)
    end
    lib.emitClient(player, lib.CLIENT_EVENT.TRON_CRASHED, {})

    -- The crash itself happens on the rider's client, take them out if it never does.
    SetTimeout(CRASH_TIMEOUT, function()
        local tron = tronGames[gameId]
        if tron and tron.riders[player] == rider and rider.alive then
            takeOut(gameId, player)
        end
    end)
end

--- Moves a rider on: crashes them when their path since the last point hits a trail,
--- otherwise extends their own trail.
---@param gameId integer
---@param tron TronGame
---@param player integer
---@param rider TronRider
local function advanceRider(gameId, tron, player, rider)
    local ped = GetPlayerPed(tostring(player))
    if ped == 0 then return end

    local position = GetEntityCoords(ped)
    local trail = rider.trail
    local previous = trail[#trail]
    if previous and #(position - previous) < POINT_DISTANCE then return end

    local owner = previous and findHitTrail(tron, player, previous, position)
    if owner then
        crash(gameId, player, owner)
        return
    end

    trail[#trail + 1] = position
    if #trail > TRAIL_POINTS then
        table.remove(trail, 1)
    end
end

---@param gameId integer
---@param tron TronGame
local function tick(gameId, tron)
    if tron.round == nil or tron.roundOver then
        return
    end

    for player, rider in pairs(tron.riders) do
        if rider.alive and not rider.crashed then
            advanceRider(gameId, tron, player, rider)
        end
    end
end

---@param gameId integer
---@return integer alive, integer? lastRider
local function countAlive(gameId)
    local alive, lastRider = 0, nil
    for player, rider in pairs(tronGames[gameId].riders) do
        if rider.alive then
            alive += 1
            lastRider = player
        end
    end
    return alive, lastRider
end

--- Ends the round once at most one rider is left, the last one wins it.
---@param gameId integer
local function checkRoundOver(gameId)
    local tron = tronGames[gameId]
    if tron == nil or tron.round == nil or tron.roundOver then
        return
    end

    local players = games.getPlayers(gameId) or {}
    local alive, lastRider = countAlive(gameId)
    if alive > 1 or #players < 2 then
        return
    end

    tron.roundOver = true

    if lastRider then
        tron.wins[lastRider] = (tron.wins[lastRider] or 0) + 1
    end

    for i = 1, #players do
        local player = players[i]
        local won = player == lastRider
        lib.notify(player, {
            title = lib.locale(won and 'tron.round_won_title' or 'tron.round_over_title'),
            description = won and lib.locale('tron.round_won') or lib.locale('tron.round_over', lastRider and GetPlayerName(lastRider) or '-'),
            type = won and 'success' or 'info',
        })
    end

    local round = tron.round
    SetTimeout(ROUND_END_DELAY, function()
        local current = tronGames[gameId]
        if current == tron and current.round == round then
            games.endRound(gameId)
        end
    end)
end

--- Takes a rider out of the round: their trail disappears and they watch the rest.
---@param gameId integer
---@param player integer
function takeOut(gameId, player)
    local tron = tronGames[gameId]
    local rider = tron and tron.riders[player]
    if rider == nil or not rider.alive then
        return
    end

    rider.alive = false
    rider.trail = {}
    broadcastState(gameId)
    checkRoundOver(gameId)
end

modes.register({
    id = 'tron',
    label = 'Tron',
    requiredPlayers = 2,
    maxPlayers = #COLORS,
    joinPolicy = 'lobby',
    lobby = true,
    onDeath = 'none',
    group = 'tron',
    rewards = serverConfig.Rewards.tron,
    spawnPoints = startPositions(),
    playerVehicle = { model = TRON.bike, type = 'bike' },
    rounds = {
        count = SETTINGS.rounds,
        duration = SETTINGS.roundDuration * 1000,
    },
    events = {
        gameCreated = function(gameId)
            local tron = { riders = {}, wins = {}, roundOver = false }
            tronGames[gameId] = tron

            CreateThread(function()
                while tronGames[gameId] == tron do
                    tick(gameId, tron)
                    Wait(TICK_INTERVAL)
                end
            end)
        end,

        gameEnded = function(gameId)
            tronGames[gameId] = nil
        end,

        playerJoined = function(gameId, player)
            local tron = tronGames[gameId]
            tron.riders[player] = { color = freeColor(tron), alive = true, crashed = false, trail = {} }
            broadcastState(gameId)
        end,

        playerLeft = function(gameId, player)
            local tron = tronGames[gameId]
            if tron == nil then
                return
            end

            tron.riders[player] = nil
            tron.wins[player] = nil
            lib.emitClient(player, lib.CLIENT_EVENT.TRON_STATE, {})

            local players = games.getPlayers(gameId) or {}
            if #players < 2 then
                games.endGame(gameId, {
                    notify = { title = lib.locale('tron.match_ended_title'), description = lib.locale('tron.match_ended'), type = 'error' },
                })
                return
            end

            broadcastState(gameId)
            checkRoundOver(gameId)
        end,

        vehicleSpawned = function(gameId, vehicle, owner)
            local tron = tronGames[gameId]
            local rider = owner and tron and tron.riders[owner]
            if rider == nil then
                return
            end

            local r, g, b = table.unpack(COLORS[rider.color].rgb)
            SetVehicleCustomPrimaryColour(vehicle, r, g, b)
            SetVehicleCustomSecondaryColour(vehicle, r, g, b)
        end,

        roundStarted = function(gameId, round)
            local tron = tronGames[gameId]
            tron.round = round
            tron.roundOver = false

            for _, rider in pairs(tron.riders) do
                rider.alive = true
                rider.crashed = false
                rider.trail = {}
            end

            broadcastState(gameId)
        end,

        playerDied = function(gameId, player)
            local tron = tronGames[gameId]
            if tron == nil then
                return
            end

            -- Lobby and between-round deaths just get the player back on a bike.
            if tron.round == nil or tron.roundOver then
                games.respawn(gameId, player)
                return
            end

            takeOut(gameId, player)
        end,

        matchEnded = function(gameId)
            local tron = tronGames[gameId]
            if tron == nil then
                return
            end

            local best, bestWins, tied = nil, 0, false
            for player, wins in pairs(tron.wins) do
                if wins > bestWins then
                    best, bestWins, tied = player, wins, false
                elseif wins == bestWins then
                    tied = true
                end
            end

            local winner = not tied and best or nil
            games.endGame(gameId, {
                winners = winner and { winner } or nil,
                notify = function(player)
                    if player == winner then
                        return { title = lib.locale('tron.won_title'), description = lib.locale('tron.won', bestWins), type = 'success' }
                    end
                    if winner then
                        return { title = lib.locale('tron.lost_title'), description = lib.locale('tron.lost', GetPlayerName(winner), bestWins), type = 'error' }
                    end
                    return { title = lib.locale('tron.lost_title'), description = lib.locale('tron.draw'), type = 'info' }
                end,
            })
        end,
    },
})
