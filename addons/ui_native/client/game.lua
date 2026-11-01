--- What every mode shares: the timer bars of the synced game state, the lobby card while a job
--- is starting, the round and team banners and the WASTED screen.

local shared = lib.hud
local hud = require('addons.ui_native.client.hud')
local scoreboard = require('addons.ui_native.client.scoreboard')
local sounds = require('addons.ui_native.client.sounds')

local LOBBY_REFRESH <const> = 2000
local ROUND_DURATION <const> = 3000
local WASTED_DURATION <const> = 3000
local WASTED_EFFECT <const> = 'DeathFailMPIn'
local TEAM_DURATION <const> = 3000
-- The locales load before this file, the timer bar titles are looked up once instead of every frame.
local TEXTS <const> = {
    starting = lib.locale('ui.hud_starting'),
    time = lib.locale('ui.hud_time'),
    round = lib.locale('ui.hud_round'),
}

---@type number? game timer when the lobby countdown ends, nil outside of a lobby
local lobbyEndsAt

--- Keeps the card up with the players who joined so far and counts down to the start.
local function runLobby()
    local nextRefresh = 0
    while lobbyEndsAt do
        local now = GetGameTimer()
        local left = lobbyEndsAt - now
        if now >= nextRefresh then
            nextRefresh = now + LOBBY_REFRESH
            CreateThread(function()
                scoreboard.refresh(lib.locale('ui.starting_in', shared.formatTime(left)))
            end)
        end

        scoreboard.draw()
        hud.timerBar(1, TEXTS.starting, shared.formatTime(left))
        sounds.timerWarning('lobby', left)
        Wait(0)
    end
    scoreboard.releaseHeadshots()
end

lib.onClient(lib.CLIENT_EVENT.GAME_LOBBY, function(payload)
    local wasInLobby = lobbyEndsAt ~= nil
    lobbyEndsAt = payload.timeLeft and GetGameTimer() + payload.timeLeft or nil

    if lobbyEndsAt and not wasInLobby then
        CreateThread(runLobby)
    end
end)

---@type ClientPayload.GameQueue? the queue the player waits in, nil outside of one
local queue
---@type number game timer when the player joined the queue
local queuedAt = 0

--- Counts the time spent waiting and how many players are in, bottom right like the lobby.
--- The texts only change once a second or when the count does, so they are built then.
local function runQueue()
    local playersTitle, waitTitle = lib.locale('ui.hud_queue_players'), lib.locale('ui.hud_queue')
    local players, waited, nextUpdate = '', '', 0
    local shown

    while queue do
        local now = GetGameTimer()
        if now >= nextUpdate or queue ~= shown then
            shown = queue
            nextUpdate = now + 1000 - (now - queuedAt - 1) % 1000
            players = ('%d/%d'):format(queue.queued or 0, queue.required or 0)
            waited = shared.formatTime(now - queuedAt)
        end

        hud.timerBar(1, playersTitle, players)
        hud.timerBar(2, waitTitle, waited)
        Wait(0)
    end
end

lib.onClient(lib.CLIENT_EVENT.GAME_QUEUE, function(payload)
    local wasQueued = queue ~= nil
    queue = payload.label and payload or nil

    if queue and not wasQueued then
        queuedAt = GetGameTimer()
        hud.midsized(queue.label:upper(), lib.locale('ui.queue_joined'), shared.HUD_COLOURS.freemode, ROUND_DURATION)
        CreateThread(runQueue)
    end
end)

---@type ClientPayload.GameState? the player's game, nil outside of one
local game
---@type number? game timer when the round runs out
local roundEndsAt
---@class TeamBar
---@field title string
---@field score string
---@field rgb integer[]?

---@type TeamBar[] own team first, built when the state changes instead of every frame
local teamBars = {}
---@type string?
local roundText

--- Every team's timer bar text, the own team first.
---@param state ClientPayload.GameState
---@return TeamBar[]
local function buildTeamBars(state)
    local teams = state.teams
    if teams == nil then return {} end

    local order = {}
    for id in pairs(teams) do
        order[#order + 1] = id
    end
    table.sort(order, function(a, b)
        if a == state.team or b == state.team then return a == state.team end
        return a < b
    end)

    local bars = {}
    for i = 1, #order do
        local team = teams[order[i]]
        bars[i] = {
            title = team.label:upper(),
            score = state.scoreLimit and ('%d/%d'):format(team.score, state.scoreLimit) or tostring(team.score),
            rgb = shared.HUD_RGB[team.colour or 0],
        }
    end
    return bars
end

-- The timer bar loop further down, it only runs while there is something to draw.
local startHud

lib.onCache('game', function(payload, previous)
    if payload == nil then
        game, roundEndsAt, teamBars, roundText = nil, nil, {}, nil
        return
    end

    game = payload
    roundEndsAt = payload.timeLeft and GetGameTimer() + payload.timeLeft or nil
    teamBars = buildTeamBars(payload)
    roundText = payload.round and payload.rounds and ('%d/%d'):format(payload.round, payload.rounds) or nil
    startHud()

    local team = payload.team and payload.teams?[payload.team]
    if team and payload.team ~= previous?.team then
        sounds.play('team')
        hud.midsized(team.label:upper(), lib.locale('gamemodes.team_assigned', team.label), team.colour or shared.HUD_COLOURS.freemode, TEAM_DURATION)
    end
end)

--- Round and time left at the bottom, then every team's score with the own team first.
local function drawGameHud()
    local index = 1
    if roundEndsAt then
        local left = roundEndsAt - GetGameTimer()
        hud.timerBar(index, TEXTS.time, shared.formatTime(left))
        sounds.timerWarning('round', left)
        index += 1
    end
    if roundText then
        hud.timerBar(index, TEXTS.round, roundText)
        index += 1
    end

    for i = 1, #teamBars do
        local bar = teamBars[i]
        hud.timerBar(index, bar.title, bar.score, bar.rgb)
        index += 1
    end
end

-- Timer bars for modes without their own, FFA has nothing to draw.
startHud = lib.activeLoop(function()
    return game and game.hud and game.state == 'running' and (roundEndsAt or game.rounds or game.teams)
end, drawGameHud)
startHud()

lib.onClient(lib.CLIENT_EVENT.GAME_ROUND, function(payload)
    sounds.play('roundStart')
    hud.midsized(lib.locale('ui.round', payload.round), lib.locale('ui.round_of', payload.round, payload.rounds), shared.HUD_COLOURS.freemode, ROUND_DURATION)
end)

lib.onClient(lib.CLIENT_EVENT.KILL_CONFIRMED, function(payload)
    sounds.play('kill')
    hud.feed(lib.locale('ui.you_killed', payload.victim))
end)

---@param entity integer
---@return string?
local function killerName(entity)
    if entity == 0 or not IsEntityAPed(entity) or not IsPedAPlayer(entity) then return nil end

    local player = NetworkGetPlayerIndexFromPed(entity)
    if player == lib.cache.playerId then return nil end
    return GetPlayerName(player)
end

local wastedShown = false

-- WASTED when the player dies on foot. Vehicle modes show their own messages for a crash.
AddEventHandler('gameEventTriggered', function(event, data)
    if event ~= 'CEventNetworkEntityDamage' then return end

    local ped = lib.cache.ped
    if wastedShown or data[1] ~= ped or not IsEntityDead(ped) or IsPedInAnyVehicle(ped, false) then
        return
    end

    wastedShown = true
    local name = killerName(data[2])
    hud.wasted(lib.locale('ui.wasted'), name and lib.locale('ui.killed_by', name) or '', WASTED_DURATION)
    AnimpostfxPlay(WASTED_EFFECT, 0, true)
    sounds.play('wasted')
end)

lib.onCache('spawned', function(spawned)
    if spawned then
        wastedShown = false
        AnimpostfxStop(WASTED_EFFECT)
    end
end)
