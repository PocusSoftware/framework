--- What every mode shares: the synced game state with its timer bars, the first person lock,
--- the lobby card while a job is starting, the round and team banners and the WASTED screen.

local hud = require('client.nativehud')
local scoreboard = require('client.ui.scoreboard')
local sounds = require('client.ui.sounds')

local LOBBY_REFRESH <const> = 2000
local ROUND_DURATION <const> = 3000
local WASTED_DURATION <const> = 3000
local WASTED_EFFECT <const> = 'DeathFailMPIn'
local TEAM_DURATION <const> = 3000
local IDLE_WAIT <const> = 500
local FIRST_PERSON_VIEW_MODE <const> = 4

---@type number? game timer when the lobby countdown ends, nil outside of a lobby
local lobbyEndsAt

--- Keeps the card up with the players who joined so far and counts down to the start.
local function runLobby()
    local nextRefresh = 0
    while lobbyEndsAt do
        local left = lobbyEndsAt - GetGameTimer()
        if GetGameTimer() >= nextRefresh then
            nextRefresh = GetGameTimer() + LOBBY_REFRESH
            CreateThread(function()
                scoreboard.refresh(lib.locale('ui.starting_in', hud.formatTime(left)))
            end)
        end

        scoreboard.draw()
        hud.timerBar(1, lib.locale('ui.hud_starting'), hud.formatTime(left))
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
            waited = hud.formatTime(now - queuedAt)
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
        hud.midsized(queue.label:upper(), lib.locale('ui.queue_joined'), hud.HUD_COLOURS.freemode, ROUND_DURATION)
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
            rgb = hud.HUD_RGB[team.colour or 0],
        }
    end
    return bars
end

lib.onClient(lib.CLIENT_EVENT.GAME_STATE, function(payload)
    if payload.mode == nil then
        game, roundEndsAt, teamBars, roundText = nil, nil, {}, nil
        lib.cache.set('game', nil)
        lib.cache.set('gameTeam', nil)
        return
    end

    local previousTeam = game and game.team
    game = payload
    roundEndsAt = payload.timeLeft and GetGameTimer() + payload.timeLeft or nil
    teamBars = buildTeamBars(payload)
    roundText = payload.round and payload.rounds and ('%d/%d'):format(payload.round, payload.rounds) or nil
    lib.cache.set('game', payload)
    lib.cache.set('gameTeam', payload.team)

    local team = payload.team and payload.teams?[payload.team]
    if team and payload.team ~= previousTeam then
        sounds.play('team')
        hud.midsized(team.label:upper(), lib.locale('gamemodes.team_assigned', team.label), team.colour or hud.HUD_COLOURS.freemode, TEAM_DURATION)
    end
end)

--- Round and time left at the bottom, then every team's score with the own team first.
local function drawGameHud()
    local index = 1
    if roundEndsAt then
        hud.timerBar(index, lib.locale('ui.hud_time'), hud.formatTime(roundEndsAt - GetGameTimer()))
        sounds.timerWarning('round', roundEndsAt - GetGameTimer())
        index += 1
    end
    if roundText then
        hud.timerBar(index, lib.locale('ui.hud_round'), roundText)
        index += 1
    end

    for i = 1, #teamBars do
        local bar = teamBars[i]
        hud.timerBar(index, bar.title, bar.score, bar.rgb)
        index += 1
    end
end

-- Timer bars for modes without their own, and the first person camera where the mode wants it.
CreateThread(function()
    while true do
        if game == nil then
            Wait(IDLE_WAIT)
        else
            -- Only every frame while there is something to draw or lock, FFA has neither.
            local drawHud = game.hud and game.state == 'running' and (roundEndsAt or game.rounds or game.teams)
            if drawHud then
                drawGameHud()
            end
            if game.firstPerson then
                SetFollowPedCamViewMode(FIRST_PERSON_VIEW_MODE)
            end
            Wait((drawHud or game.firstPerson) and 0 or IDLE_WAIT)
        end
    end
end)

lib.onClient(lib.CLIENT_EVENT.GAME_ROUND, function(payload)
    sounds.play('roundStart')
    hud.midsized(lib.locale('ui.round', payload.round), lib.locale('ui.round_of', payload.round, payload.rounds), hud.HUD_COLOURS.freemode, ROUND_DURATION)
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
