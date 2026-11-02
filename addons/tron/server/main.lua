local modes = lib.gamemode
local games = lib.game
local config = require('addons.tron.shared.config')
local serverConfig = require('addons.tron.server.config')

local TRON <const> = config.Tron
local SETTINGS <const> = serverConfig.Tron
local COLORS <const> = TRON.colors
local POWERUPS <const> = TRON.powerups
local SUDDEN_DEATH <const> = TRON.suddenDeath
local TICK_INTERVAL <const> = SETTINGS.tickInterval
local CRASH_RADIUS <const> = SETTINGS.crashRadius
local OWN_TRAIL_GRACE <const> = SETTINGS.ownTrailGrace
local CRASH_TIMEOUT <const> = SETTINGS.crashTimeout * 1000
local RESPAWN_DELAY <const> = SETTINGS.respawnDelay * 1000
local RESPAWN_GRACE <const> = TRON.respawnGrace * 1000
local MATCH_DURATION <const> = SETTINGS.matchDuration * 1000
local LIVES <const> = SETTINGS.lives
local TRAIL_POINTS <const> = TRON.trailPoints
local POINT_DISTANCE <const> = TRON.trailPointDistance
local TRAIL_OFFSET <const> = TRON.trailOffset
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
---@field lives integer 0 once out of the match
---@field crashed boolean waiting for the crash to arrive as a death
---@field ready boolean on their bike, set once their spawn is confirmed
---@field graceUntil integer game timer until which trails can not hit the rider
---@field trail vector3[]

---@class TronPickup
---@field kind 'boost' | 'zoned' | 'hop'
---@field coords vector3

---@class TronGame
---@field running boolean
---@field riders table<integer, TronRider>
---@field pickups table<integer, TronPickup>
---@field nextPickupId integer
---@field nextPickupAt integer
---@field zoneStartedAt integer? set while sudden death runs
---@field endsAt integer? game timer when time runs out

---@type table<integer, TronGame>
local tronGames = {}

---@param tron TronGame
---@return number? radius of the sudden death dome
local function zoneRadius(tron)
    if tron.zoneStartedAt == nil then return nil end

    local progress = math.min((GetGameTimer() - tron.zoneStartedAt) / (SUDDEN_DEATH.shrinkTime * 1000), 1.0)
    return SUDDEN_DEATH.startRadius + (SUDDEN_DEATH.endRadius - SUDDEN_DEATH.startRadius) * progress
end

---@param gameId integer
local function broadcastState(gameId)
    local tron = tronGames[gameId]
    local players = games.getPlayers(gameId)
    if tron == nil or players == nil then
        return
    end

    local riders, lives, ready = {}, {}, {}
    for player, rider in pairs(tron.riders) do
        if rider.lives > 0 then
            riders[tostring(player)] = rider.color
            lives[tostring(player)] = rider.lives
            ready[tostring(player)] = rider.ready
        end
    end

    local pickups = {}
    for id, pickup in pairs(tron.pickups) do
        pickups[tostring(id)] = { kind = pickup.kind, coords = pickup.coords }
    end

    local payload = {
        running = tron.running,
        riders = riders,
        lives = lives,
        ready = ready,
        pickups = pickups,
        zoneElapsed = tron.zoneStartedAt and GetGameTimer() - tron.zoneStartedAt,
        timeLeft = tron.endsAt and not tron.zoneStartedAt and math.max(tron.endsAt - GetGameTimer(), 0) or nil,
    }
    for i = 1, #players do
        lib.emitClient(players[i], lib.CLIENT_EVENT.TRON_STATE, payload)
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
    local ap = (p - a).xy
    local lengthSq = ab.x * ab.x + ab.y * ab.y
    local t = lengthSq > 0 and math.max(0, math.min(1, (ap.x * ab.x + ap.y * ab.y) / lengthSq)) or 0
    return #((a.xy + ab * t) - p.xy)
end

--- Whether moving from `from` to `to` touches the wall between `a` and `b`. Hopping over it
--- puts the bike above the wall's top.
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

local loseLife

---@param gameId integer
---@param player integer
---@param owner integer? whose trail it was, nil for the sudden death dome
local function crash(gameId, player, owner)
    local rider = tronGames[gameId].riders[player]
    rider.crashed = true

    if owner and owner ~= player then
        games.creditDeath(player, owner)
    end
    lib.emitClient(player, lib.CLIENT_EVENT.TRON_CRASHED, {})

    -- The crash itself happens on the rider's client, count it anyway if it never does.
    SetTimeout(CRASH_TIMEOUT, function()
        local tron = tronGames[gameId]
        if tron and tron.riders[player] == rider and rider.crashed then
            loseLife(gameId, player)
        end
    end)
end

---@param tron TronGame
---@param player integer
---@param position vector3
local function collectPickup(tron, player, position)
    for id, pickup in pairs(tron.pickups) do
        if #(pickup.coords - position) <= POWERUPS.pickupRadius then
            tron.pickups[id] = nil
            lib.emitClient(player, lib.CLIENT_EVENT.TRON_POWERUP, { kind = pickup.kind })
            return true
        end
    end
    return false
end

--- Where a rider's trail comes out, the back of their bike. Matches the client's `trailEnd`.
---@param ped integer
---@param position vector3
---@return vector3
local function trailEnd(ped, position)
    local vehicle = GetVehiclePedIsIn(ped, false)
    local heading = math.rad(GetEntityHeading(vehicle ~= 0 and vehicle or ped))
    return position - vec3(-math.sin(heading), math.cos(heading), 0.0) * TRAIL_OFFSET
end

--- Moves a rider on: crashes them when their path since the last point hits a trail or leaves
--- the sudden death dome, otherwise extends their own trail. Returns whether pickups changed.
---@param gameId integer
---@param tron TronGame
---@param player integer
---@param rider TronRider
---@return boolean
local function advanceRider(gameId, tron, player, rider)
    local ped = GetPlayerPed(tostring(player))
    if ped == 0 then return false end

    local position = GetEntityCoords(ped)
    local picked = collectPickup(tron, player, position)

    local radius = zoneRadius(tron)
    if radius and #(position.xy - TRON.center.xy) > radius then
        crash(gameId, player, nil)
        return picked
    end

    -- A rider in spawn protection leaves no trail, it starts once the grace is over.
    if GetGameTimer() < rider.graceUntil then return picked end

    local trail = rider.trail
    local previous = trail[#trail]
    local back = trailEnd(ped, position)
    if previous and #(back - previous) < POINT_DISTANCE then return picked end

    -- From the last trail point up to the rider, the whole bike's way since then.
    local owner = previous and findHitTrail(tron, player, previous, position)
    if owner then
        crash(gameId, player, owner)
        return picked
    end

    trail[#trail + 1] = back
    if #trail > TRAIL_POINTS then
        table.remove(trail, 1)
    end
    return picked
end

---@param tron TronGame
---@return boolean added
local function spawnPickup(tron)
    local count = 0
    for _ in pairs(tron.pickups) do count += 1 end
    if count >= POWERUPS.max then return false end

    local angle = math.random() * math.pi * 2
    local distance = math.sqrt(math.random()) * POWERUPS.spawnRadius
    local center = TRON.center
    local kinds = POWERUPS.kinds

    tron.nextPickupId += 1
    tron.pickups[tron.nextPickupId] = {
        kind = kinds[math.random(#kinds)],
        coords = vec3(center.x + math.cos(angle) * distance, center.y + math.sin(angle) * distance, center.z + 0.5),
    }
    return true
end

---@param gameId integer
---@param tron TronGame
local function tick(gameId, tron)
    if not tron.running then
        return
    end

    local changed = false
    if GetGameTimer() >= tron.nextPickupAt then
        tron.nextPickupAt = GetGameTimer() + POWERUPS.interval * 1000
        changed = spawnPickup(tron)
    end

    for player, rider in pairs(tron.riders) do
        if rider.lives > 0 and rider.ready and not rider.crashed then
            changed = advanceRider(gameId, tron, player, rider) or changed
        end
    end

    if changed then
        broadcastState(gameId)
    end
end

---@param tron TronGame
---@return integer[]
local function ridersLeft(tron)
    local list = {}
    for player, rider in pairs(tron.riders) do
        if rider.lives > 0 then
            list[#list + 1] = player
        end
    end
    return list
end

---@param gameId integer
---@param winner integer?
local function finish(gameId, winner)
    local tron = tronGames[gameId]
    tron.running = false

    -- The winner first, everyone else shares the places by the lives they had left.
    local scores = {}
    for player, rider in pairs(tron.riders) do
        scores[player] = player == winner and math.huge or rider.lives
    end

    games.endGame(gameId, {
        winners = winner and { winner } or nil,
        draw = winner == nil,
        positions = games.positionsFrom(scores),
        notify = function(player)
            if player == winner then
                return { title = lib.locale('tron.won_title'), description = lib.locale('tron.won'), type = 'success' }
            end
            if winner then
                return { title = lib.locale('tron.lost_title'), description = lib.locale('tron.lost', GetPlayerName(tostring(winner))), type = 'error' }
            end
            return { title = lib.locale('tron.lost_title'), description = lib.locale('tron.draw'), type = 'info' }
        end,
    })
end

--- Ends the match once at most one rider has lives left.
---@param gameId integer
local function checkFinished(gameId)
    local tron = tronGames[gameId]
    if tron == nil or not tron.running then
        return
    end

    local left = ridersLeft(tron)
    if #left <= 1 then
        finish(gameId, left[1])
    end
end

--- Takes a life, then respawns the rider on a new bike or leaves them watching when none are left.
---@param gameId integer
---@param player integer
function loseLife(gameId, player)
    local tron = tronGames[gameId]
    local rider = tron and tron.riders[player]
    if rider == nil or rider.lives <= 0 then
        return
    end

    rider.crashed = false
    rider.ready = false
    rider.lives -= 1
    rider.trail = {}
    broadcastState(gameId)

    if rider.lives > 0 then
        SetTimeout(RESPAWN_DELAY, function()
            if tronGames[gameId] == tron and tron.running and rider.lives > 0 then
                games.respawn(gameId, player)
            end
        end)
    end

    checkFinished(gameId)
end

--- Time is up: the most lives wins, a tie goes to sudden death where every death is the last.
---@param gameId integer
local function timeUp(gameId)
    local tron = tronGames[gameId]
    if tron == nil or not tron.running or tron.zoneStartedAt then
        return
    end

    local best, leaders = 0, {}
    for player, rider in pairs(tron.riders) do
        if rider.lives > best then
            best, leaders = rider.lives, { player }
        elseif rider.lives == best and best > 0 then
            leaders[#leaders + 1] = player
        end
    end

    if #leaders <= 1 then
        finish(gameId, leaders[1])
        return
    end

    for player, rider in pairs(tron.riders) do
        if rider.lives == best then
            rider.lives = 1
            lib.notify(player, { title = lib.locale('tron.sudden_death_title'), description = lib.locale('tron.sudden_death'), type = 'warning' })
        elseif rider.lives > 0 then
            -- Behind the leaders, out of the match. Their crash costs nothing more.
            rider.lives = 0
            rider.trail = {}
            lib.emitClient(player, lib.CLIENT_EVENT.TRON_CRASHED, {})
        end
    end

    tron.zoneStartedAt = GetGameTimer()
    broadcastState(gameId)
end

--- A rider's spawn finished: their bike is on the start row, so their trail starts here.
lib.onServer(lib.SERVER_EVENT.PLAYER_SPAWNED, function(src)
    local gameId = games.getFromPlayer(src)
    local tron = gameId and tronGames[gameId]
    if not tron or not tron.running then
        return
    end

    local rider = tron.riders[src]
    if rider == nil or rider.lives <= 0 then
        return
    end

    rider.ready = true
    rider.trail = {}
    rider.graceUntil = GetGameTimer() + RESPAWN_GRACE
    broadcastState(gameId --[[@as integer]])
end)

modes.register({
    id = 'tron',
    label = lib.locale('tron.label'),
    requiredPlayers = 2,
    maxPlayers = #COLORS,
    joinPolicy = 'lobby',
    lobby = true,
    onDeath = 'none',
    hud = false, -- draws its own timer bars
    group = 'tron',
    rewards = serverConfig.Rewards.tron,
    options = { music = 'BKR_DEADLINE_START_MUSIC' },
    spawnPoints = startPositions(),
    scoreboard = function(gameId, player)
        local rider = tronGames[gameId]?.riders[player]
        if rider == nil then return nil end
        return { text = lib.locale('tron.hud_lives', rider.lives), colour = COLORS[rider.color].hudColour }
    end,
    playerVehicle = { model = TRON.bike, type = 'bike' },
    events = {
        gameCreated = function(gameId)
            local tron = { running = false, riders = {}, pickups = {}, nextPickupId = 0, nextPickupAt = 0 }
            tronGames[gameId] = tron

            games.addTick(gameId, TICK_INTERVAL, function()
                tick(gameId, tron)
            end)
        end,

        gameStarted = function(gameId)
            local tron = tronGames[gameId]
            tron.running = true
            tron.endsAt = MATCH_DURATION > 0 and GetGameTimer() + MATCH_DURATION or nil
            tron.nextPickupAt = GetGameTimer() + POWERUPS.interval * 1000

            -- Everyone is spawned onto the start row now, trails begin once they are there.
            for _, rider in pairs(tron.riders) do
                rider.ready = false
                rider.trail = {}
            end
            broadcastState(gameId)

            if MATCH_DURATION > 0 then
                SetTimeout(MATCH_DURATION, function()
                    if tronGames[gameId] == tron then
                        timeUp(gameId)
                    end
                end)
            end
        end,

        gameEnded = function(gameId)
            tronGames[gameId] = nil
        end,

        playerJoined = function(gameId, player)
            local tron = tronGames[gameId]
            tron.riders[player] = { color = freeColor(tron), lives = LIVES, crashed = false, ready = false, graceUntil = 0, trail = {} }
            broadcastState(gameId)
        end,

        playerLeft = function(gameId, player)
            local tron = tronGames[gameId]
            if tron == nil then
                return
            end

            tron.riders[player] = nil
            lib.emitClient(player, lib.CLIENT_EVENT.TRON_STATE, {})

            local players = games.getPlayers(gameId) or {}
            if #players < 2 then
                games.endGame(gameId, {
                    notify = { title = lib.locale('tron.match_ended_title'), description = lib.locale('tron.match_ended'), type = 'error' },
                })
                return
            end

            broadcastState(gameId)
            checkFinished(gameId)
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

        playerDied = function(gameId, player)
            local tron = tronGames[gameId]
            if tron == nil then
                return
            end

            -- Lobby deaths cost nothing, the rider just gets back on a bike.
            if not tron.running then
                games.respawn(gameId, player)
                return
            end

            loseLife(gameId, player)
        end,
    },
})
