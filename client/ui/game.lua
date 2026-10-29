--- The game moments every mode shares: the lobby card while a job is starting, the round
--- banner and the WASTED screen.

local hud = require('client.nativehud')
local scoreboard = require('client.ui.scoreboard')

local LOBBY_REFRESH <const> = 2000
local ROUND_DURATION <const> = 3000
local WASTED_DURATION <const> = 3000
local WASTED_EFFECT <const> = 'DeathFailMPIn'

---@type number? game timer when the lobby countdown ends, nil outside of a lobby
local lobbyEndsAt

---@param ms number
---@return string
local function formatTime(ms)
    local seconds = math.max(math.ceil(ms / 1000), 0)
    return ('%02d:%02d'):format(seconds // 60, seconds % 60)
end

--- Keeps the card up with the players who joined so far and counts down to the start.
local function runLobby()
    local nextRefresh = 0
    while lobbyEndsAt do
        local left = lobbyEndsAt - GetGameTimer()
        if GetGameTimer() >= nextRefresh then
            nextRefresh = GetGameTimer() + LOBBY_REFRESH
            CreateThread(function()
                scoreboard.refresh(lib.locale('ui.starting_in', formatTime(left)))
            end)
        end

        scoreboard.draw()
        hud.timerBar(1, lib.locale('ui.hud_starting'), formatTime(left))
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

lib.onClient(lib.CLIENT_EVENT.GAME_ROUND, function(payload)
    hud.midsized(lib.locale('ui.round', payload.round), lib.locale('ui.round_of', payload.round, payload.rounds), hud.HUD_COLOURS.freemode, ROUND_DURATION)
end)

lib.onClient(lib.CLIENT_EVENT.KILL_CONFIRMED, function(payload)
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
    PlaySoundFrontend(-1, 'MP_Flash', 'WastedSounds', true)
end)

lib.onCache('spawned', function(spawned)
    if spawned then
        wastedShown = false
        AnimpostfxStop(WASTED_EFFECT)
    end
end)
