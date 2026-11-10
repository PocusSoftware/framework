local games = core.game
local config = require('addons.tron.config.shared')
local serverConfig = require('addons.tron.config.server')
local collision = require('addons.tron.server.collision')
local pickups = require('addons.tron.server.pickups')
local findHitTrail = collision.findHitTrail
local collectPickup, spawnPickup = pickups.collect, pickups.spawn

local TRON <const> = config.Tron
local SETTINGS <const> = serverConfig.Tron
local COLORS <const> = TRON.colors
local POWERUPS <const> = TRON.powerups
local SUDDEN_DEATH <const> = TRON.suddenDeath
local CRASH_TIMEOUT <const> = SETTINGS.crashTimeout * 1000
local RESPAWN_DELAY <const> = SETTINGS.respawnDelay * 1000
local TRAIL_POINTS <const> = TRON.trailPoints
local POINT_DISTANCE <const> = TRON.trailPointDistance
local TRAIL_OFFSET <const> = TRON.trailOffset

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

    local pickupList = {}
    for id, pickup in pairs(tron.pickups) do
        pickupList[tostring(id)] = { kind = pickup.kind, coords = pickup.coords }
    end

    local payload = {
        running = tron.running,
        riders = riders,
        lives = lives,
        ready = ready,
        pickups = pickupList,
        zoneElapsed = tron.zoneStartedAt and GetGameTimer() - tron.zoneStartedAt,
        timeLeft = tron.endsAt and not tron.zoneStartedAt and math.max(tron.endsAt - GetGameTimer(), 0) or nil,
    }
    for i = 1, #players do
        lib.emitClient(players[i], lib.CLIENT_EVENT.TRON_STATE, payload)
    end
end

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

    games.after(gameId, CRASH_TIMEOUT, function()
        if tronGames[gameId].riders[player] == rider and rider.crashed then
            loseLife(gameId, player)
        end
    end)
end

---@param ped integer
---@param position vector3
---@return vector3
local function trailEnd(ped, position)
    local vehicle = GetVehiclePedIsIn(ped, false)
    local heading = math.rad(GetEntityHeading(vehicle ~= 0 and vehicle or ped))
    return position - vec3(-math.sin(heading), math.cos(heading), 0.0) * TRAIL_OFFSET
end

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

    if GetGameTimer() < rider.graceUntil then return picked end

    local trail = rider.trail
    local previous = trail[#trail]
    local back = trailEnd(ped, position)
    if previous and #(back - previous) < POINT_DISTANCE then return picked end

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

---@param gameId integer
local function checkFinished(gameId)
    local tron = tronGames[gameId]
    if tron == nil or not tron.running then
        return
    end

    local left = ridersLeft(tron)
    if next(tron.riders) ~= nil and next(tron.riders, next(tron.riders)) == nil then
        return
    end

    if #left <= 1 then
        finish(gameId, left[1])
    end
end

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
        games.after(gameId, RESPAWN_DELAY, function()
            if tron.running and rider.lives > 0 then
                games.respawn(gameId, player)
            end
        end)
    end

    checkFinished(gameId)
end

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
            rider.lives = 0
            rider.trail = {}
            lib.emitClient(player, lib.CLIENT_EVENT.TRON_CRASHED, {})
        end
    end

    tron.zoneStartedAt = GetGameTimer()
    broadcastState(gameId)
end

return {
    games = tronGames,
    broadcastState = broadcastState,
    freeColor = freeColor,
    tick = tick,
    checkFinished = checkFinished,
    loseLife = loseLife,
    timeUp = timeUp,
}
