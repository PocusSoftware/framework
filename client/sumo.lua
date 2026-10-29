local Config = require('shared.config')
local hud = require('client.nativehud')
local sounds = require('client.ui.sounds')
local effects = require('client.ui.effects')

local SUMO <const> = Config.Sumo
local COLORS <const> = SUMO.colors
local SUDDEN_DEATH <const> = SUMO.suddenDeath
local ARENA <const> = SUMO.arena
local MAX_ARENA_BLOCKS <const> = 400
local IDLE_WAIT <const> = 500
local SPECTATE_HEIGHT <const> = 25.0
local INPUT_VEH_EXIT <const> = 75
local INPUT_VEH_HANDBRAKE <const> = 76
local MARKER_SPHERE <const> = 28
local SHARD_DURATION <const> = 4000
local FLAG_FLY_THROUGH_WINDSCREEN <const> = 32
local SUDDEN_DEATH_RGB <const> = { 255, 60, 60 }

---@type table<integer, integer>? server id -> colour index, nil outside of sumo
local players
local running = false
local round = 0
local rounds = 0
---@type table<integer, boolean>
local alive = {}
---@type table<integer, integer>
local wins = {}
---@type number? game timer when the sudden death dome started shrinking
local zoneStart
---@type number? game timer when time runs out
local endsAt

local function reset()
    players, running, round, rounds, alive, wins, zoneStart, endsAt = nil, false, 0, 0, {}, {}, nil, nil
    SetPedConfigFlag(lib.cache.ped, FLAG_FLY_THROUGH_WINDSCREEN, true)
end

---@param serverId integer
---@return string
local function playerName(serverId)
    return GetPlayerName(GetPlayerFromServerId(serverId))
end

lib.onClient(lib.CLIENT_EVENT.SUMO_STATE, function(payload)
    if payload.players == nil then
        reset()
        return
    end

    local newPlayers, newAlive, newWins = {}, {}, {}
    for serverId, color in pairs(payload.players) do
        local id = tonumber(serverId) --[[@as integer]]
        newPlayers[id] = color
        newAlive[id] = payload.alive[serverId] == true
        newWins[id] = payload.wins[serverId] or 0
    end

    local me = lib.cache.serverId
    local justOut = running and payload.running and alive[me] and not newAlive[me]
    local suddenDeathStarted = zoneStart == nil and payload.zoneElapsed ~= nil
    local roundStarted = payload.running and (payload.round or 0) > round

    -- The Sumo knock out sound for every car that just left the platform.
    if running and payload.running and not roundStarted then
        for id in pairs(alive) do
            if alive[id] and not newAlive[id] then
                sounds.play('vehicleOut')
                break
            end
        end
    end

    players, alive, wins, running = newPlayers, newAlive, newWins, payload.running == true
    round, rounds = payload.round or 0, payload.rounds or 0
    zoneStart = payload.zoneElapsed and GetGameTimer() - payload.zoneElapsed or nil
    endsAt = payload.timeLeft and GetGameTimer() + payload.timeLeft or nil

    if roundStarted then
        sounds.play('roundStart')
        hud.midsized(lib.locale('ui.round', round), lib.locale('ui.round_of', round, rounds), hud.HUD_COLOURS.freemode, SHARD_DURATION)
    elseif suddenDeathStarted then
        sounds.play('flash')
        hud.shard(lib.locale('sumo.sudden_death_title'), lib.locale('sumo.sudden_death'), SHARD_DURATION)
    elseif justOut then
        hud.shard(lib.locale('sumo.out_title'), lib.locale('sumo.out'), SHARD_DURATION)
    end
end)

lib.onClient(lib.CLIENT_EVENT.SUMO_ROUND_ENDED, function(payload)
    sounds.play('roundEnd')
    local winner = payload.winner

    -- Confetti over the last car on the platform, in its colour.
    local winnerPlayer = winner and GetPlayerFromServerId(winner) or -1
    if winnerPlayer ~= -1 then
        local color = players and players[winner]
        effects.burst('confetti', GetEntityCoords(GetPlayerPed(winnerPlayer)) + vec3(0.0, 0.0, 1.5), color and COLORS[color].rgb)
    end
    local colours = hud.HUD_COLOURS
    if winner == nil then
        hud.midsized(lib.locale('sumo.round_draw_title'), lib.locale('sumo.round_draw'), colours.grey, SHARD_DURATION)
    elseif winner == lib.cache.serverId then
        hud.midsized(lib.locale('sumo.round_won_title'), lib.locale('sumo.round_won'), colours.green, SHARD_DURATION)
    else
        hud.midsized(lib.locale('sumo.round_lost_title'), lib.locale('sumo.round_lost', playerName(winner)), colours.red, SHARD_DURATION)
    end
end)

local function drawZone()
    if zoneStart == nil then return end

    local progress = math.min((GetGameTimer() - zoneStart) / (SUDDEN_DEATH.shrinkTime * 1000), 1.0)
    local diameter = (SUDDEN_DEATH.startRadius + (SUDDEN_DEATH.endRadius - SUDDEN_DEATH.startRadius) * progress) * 2
    local center = SUMO.center
    -- No texture dictionary means the plain marker, an empty string crashes the native.
    ---@diagnostic disable-next-line: param-type-mismatch
    DrawMarker(MARKER_SPHERE, center.x, center.y, center.z, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, diameter, diameter, diameter, 255, 40, 40, 60, false, false, 2, false, nil, nil, false)
end

--- Keeps the player in an unbreakable car with no handbrake, as in GTA Online.
local function controlCar()
    DisableControlAction(0, INPUT_VEH_EXIT, true)
    DisableControlAction(0, INPUT_VEH_HANDBRAKE, true)

    local ped = lib.cache.ped
    SetPedConfigFlag(ped, FLAG_FLY_THROUGH_WINDSCREEN, false)

    local vehicle = GetVehiclePedIsIn(ped, false)
    if vehicle ~= 0 then
        SetEntityInvincible(vehicle, true)
    end
end

---@param ms number
---@return string
local function formatTime(ms)
    local seconds = math.max(math.ceil(ms / 1000), 0)
    return ('%02d:%02d'):format(seconds // 60, seconds % 60)
end

--- GTA Online style timer bars: time or sudden death at the bottom, the round above, then
--- every player's round wins.
local function drawHud()
    if round == 0 then return end

    if zoneStart then
        hud.timerBar(1, lib.locale('sumo.hud_sudden_death'), '', SUDDEN_DEATH_RGB)
    elseif endsAt then
        hud.timerBar(1, lib.locale('sumo.hud_time'), formatTime(endsAt - GetGameTimer()))
        sounds.timerWarning('sumo', endsAt - GetGameTimer())
    end

    hud.timerBar(2, lib.locale('sumo.hud_round'), ('%d/%d'):format(round, rounds))

    local index = 3
    for serverId, color in pairs(players --[[@as table<integer, integer>]]) do
        hud.timerBar(index, playerName(serverId), lib.locale('sumo.hud_wins', wins[serverId] or 0), COLORS[color].rgb)
        index += 1
    end
end

--- Hides a player who is out above the arena until the next round.
local function parkSpectator()
    local ped = lib.cache.ped
    if not lib.cache.spawned or not IsEntityVisible(ped) then return end

    local center = SUMO.center
    SetEntityVisible(ped, false, false)
    SetEntityCollision(ped, false, false)
    SetEntityCoordsNoOffset(ped, center.x, center.y, center.z + SPECTATE_HEIGHT, false, false, false)
    FreezeEntityPosition(ped, true)
end

---@type integer[]
local arenaBlocks = {}

--- Lays the arena floor out of blocks of `arena.model`, flat and frozen. Only on this client,
--- so routing buckets do not matter, and built once at start so it is there before any car.
local function buildArena()
    local model = joaat(ARENA.model) & 0xFFFFFFFF
    if not IsModelInCdimage(model) then
        print(('sumo arena model %s does not exist'):format(ARENA.model))
        return
    end

    RequestModel(model)
    while not HasModelLoaded(model) do
        Wait(0)
    end

    local min, max = GetModelDimensions(model)
    local size = max - min
    local center = SUMO.center
    local top = center.z - ARENA.floorDepth
    local steps = math.ceil(ARENA.radius / math.min(size.x, size.y))

    for x = -steps, steps do
        for y = -steps, steps do
            local offset = vec2(x * size.x, y * size.y)
            if #offset <= ARENA.radius and #arenaBlocks < MAX_ARENA_BLOCKS then
                -- Placed by the model's middle, its top flush with the floor.
                local position = center.xy + offset - vec2(min.x + max.x, min.y + max.y) / 2
                local block = CreateObjectNoOffset(model, position.x, position.y, top - max.z, false, false, false)
                FreezeEntityPosition(block, true)
                SetObjectTextureVariation(block, ARENA.tints[(x + y) % #ARENA.tints + 1])
                arenaBlocks[#arenaBlocks + 1] = block
            end
        end
    end
    SetModelAsNoLongerNeeded(model)
end

CreateThread(buildArena)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= lib.cache.resource then return end

    for i = 1, #arenaBlocks do
        if DoesEntityExist(arenaBlocks[i]) then
            DeleteEntity(arenaBlocks[i])
        end
    end
end)

-- Draws the arena, controls the car and parks players who are out.
CreateThread(function()
    while true do
        if not players then
            Wait(IDLE_WAIT)
        else
            drawZone()
            drawHud()

            if running and not alive[lib.cache.serverId] then
                parkSpectator()
            else
                controlCar()
            end

            Wait(0)
        end
    end
end)
