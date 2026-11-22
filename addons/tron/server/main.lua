local modes = core.gamemode
local games = core.game
local config = require('addons.tron.config.shared')
local serverConfig = require('addons.tron.config.server')
local game = require('addons.tron.server.game')
local trailWindow = require('addons.tron.shared.trail')

local TRON <const> = config.Tron
local SETTINGS <const> = serverConfig.Tron
local COLORS <const> = TRON.colors
local POWERUPS <const> = TRON.powerups
local TICK_INTERVAL <const> = SETTINGS.tickInterval
local RESPAWN_GRACE <const> = TRON.respawnGrace * 1000
local MATCH_DURATION <const> = SETTINGS.matchDuration * 1000
local LIVES <const> = SETTINGS.lives

local tronGames = game.games
local tick = game.tick

---@return vector4[]
local function startPositions()
    local center = TRON.coords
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
    rider.trail = trailWindow.new()
    rider.graceUntil = GetGameTimer() + RESPAWN_GRACE
    game.broadcastState(gameId --[[@as integer]])
end)

modes.register({
    id = 'tron',
    label = lib.locale('tron.label'),
    requiredPlayers = 2,
    maxPlayers = #COLORS,
    joinPolicy = 'lobby',
    lobby = true,
    onDeath = 'none',
    hud = false,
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

            for _, rider in pairs(tron.riders) do
                rider.ready = false
                rider.trail = trailWindow.new()
            end
            game.broadcastState(gameId)

            if MATCH_DURATION > 0 then
                games.after(gameId, MATCH_DURATION, function()
                    game.timeUp(gameId)
                end)
            end
        end,

        gameEnded = function(gameId)
            tronGames[gameId] = nil
        end,

        playerJoined = function(gameId, player)
            local tron = tronGames[gameId]
            tron.riders[player] = { color = game.freeColor(tron), lives = LIVES, crashed = false, ready = false, graceUntil = 0, trail = trailWindow.new() }
            game.broadcastState(gameId)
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

            game.broadcastState(gameId)
            game.checkFinished(gameId)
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

            if not tron.running then
                games.respawn(gameId, player)
                return
            end

            game.loseLife(gameId, player)
        end,
    },
})
