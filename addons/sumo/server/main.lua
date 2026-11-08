local modes = core.gamemode
local games = core.game
local config = require('addons.sumo.config.shared')
local serverConfig = require('addons.sumo.config.server')
local game = require('addons.sumo.server.game')

local SUMO <const> = config.Sumo
local SETTINGS <const> = serverConfig.Sumo
local COLORS <const> = SUMO.colors
local TICK_INTERVAL <const> = SETTINGS.tickInterval

local sumoGames = game.games
local tick = game.tick

---@return vector4[]
local function startPositions()
    local count = #COLORS
    local center = SUMO.center
    local positions = {}

    for i = 1, count do
        local slot, bits, n = 0, i - 1, count // 2
        while n > 0 do
            if bits & 1 == 1 then slot += n end
            bits = bits >> 1
            n = n // 2
        end

        local angle = slot / count * math.pi * 2
        local point = center.xy + vec2(math.cos(angle), math.sin(angle)) * SUMO.startRadius
        positions[i] = vec4(point.x, point.y, center.z, math.deg(angle) + 90.0)
    end
    return positions
end

lib.onServer(lib.SERVER_EVENT.PLAYER_SPAWNED, function(src)
    local gameId = games.getFromPlayer(src)
    local sumo = gameId and sumoGames[gameId]
    local data = sumo and sumo.players[src]
    if data == nil or not data.alive then
        return
    end

    data.ready = true
end)

modes.register({
    id = 'sumo',
    label = lib.locale('sumo.label'),
    requiredPlayers = 2,
    maxPlayers = #COLORS,
    joinPolicy = 'lobby',
    lobby = true,
    countdown = true,
    onDeath = 'none',
    hud = false,
    group = 'sumo',
    rewards = serverConfig.Rewards.sumo,
    options = { music = 'PENNED_IN_START_MUSIC' },
    spawnPoints = startPositions(),
    scoreboard = function(gameId, player)
        local data = sumoGames[gameId]?.players[player]
        if data == nil then return nil end
        return { text = lib.locale('sumo.hud_wins', data.wins), colour = COLORS[data.color].hudColour }
    end,
    playerVehicle = { model = SUMO.vehicle },
    events = {
        gameCreated = function(gameId)
            local sumo = { running = false, round = 0, roundToken = 0, players = {} }
            sumoGames[gameId] = sumo

            games.addTick(gameId, TICK_INTERVAL, function()
                tick(gameId, sumo)
            end)
        end,

        gameStarted = function(gameId)
            game.startRound(gameId)
        end,

        gameEnded = function(gameId)
            sumoGames[gameId] = nil
        end,

        playerJoined = function(gameId, player)
            local sumo = sumoGames[gameId]
            sumo.players[player] = { color = game.freeColor(sumo), alive = true, ready = false, wins = 0 }
            game.broadcastState(gameId)
        end,

        playerLeft = function(gameId, player)
            local sumo = sumoGames[gameId]
            if sumo == nil then
                return
            end

            sumo.players[player] = nil
            lib.emitClient(player, lib.CLIENT_EVENT.SUMO_STATE, {})

            local players = games.getPlayers(gameId) or {}
            if #players < 2 then
                games.endGame(gameId, {
                    notify = { title = lib.locale('sumo.match_ended_title'), description = lib.locale('sumo.match_ended'), type = 'error' },
                })
                return
            end

            game.broadcastState(gameId)
            game.checkRoundOver(gameId)
        end,

        vehicleSpawned = function(gameId, vehicle, owner)
            local sumo = sumoGames[gameId]
            local data = owner and sumo and sumo.players[owner]
            if data == nil then
                return
            end

            local r, g, b = table.unpack(COLORS[data.color].rgb)
            SetVehicleCustomPrimaryColour(vehicle, r, g, b)
            SetVehicleCustomSecondaryColour(vehicle, r, g, b)
        end,

        playerDied = function(gameId, player)
            local sumo = sumoGames[gameId]
            if sumo == nil then
                return
            end

            if sumo.running then
                game.eliminate(gameId, player)
            elseif sumo.round == 0 then
                games.respawn(gameId, player)
            end
        end,
    },
})
