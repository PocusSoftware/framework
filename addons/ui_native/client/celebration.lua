
local scaleform = require('addons.ui_native.client.scaleform')
local hud = core.hud
local sounds = require('addons.ui_native.client.sounds')
local effects = require('addons.ui_native.client.effects')

local WALL <const> = 'ending'
local BACKGROUND_ALPHA <const> = 70
local BACKGROUND_SHARD <const> = 1
local FALLBACK_DURATION <const> = 6000
local END_PADDING <const> = 700
local FIREWORK_HEIGHT <const> = 12.0

local showing = false

---@param movies integer[]
---@param method string
---@param ... any
local function callAll(movies, method, ...)
    for i = 1, #movies do
        scaleform.call(movies[i], method, WALL, ...)
    end
end

---@param movies integer[]
---@param payload ClientPayload.GameResult
local function fillWall(movies, payload)
    local outcome = payload.outcome

    if payload.position then
        callAll(movies, 'ADD_POSITION_TO_WALL', payload.position)
    end

    if outcome == 'draw' then
        callAll(movies, 'ADD_MISSION_RESULT_TO_WALL', payload.label, lib.locale('ui.draw'), '', true, true, true, 100, hud.HUD_COLOURS.white)
    else
        callAll(movies, 'ADD_WINNER_TO_WALL', outcome == 'won' and 'CELEB_WINNER' or 'CELEB_LOSER', GetPlayerName(lib.cache.playerId), '', 0, false, '', false)
    end

    local rewards = payload.extensions?.economy or (payload --[[@as { xp?: integer, money?: integer }]])
    local xp = rewards.xp or 0
    local money = rewards.money or 0
    local current = lib.cache.progression
    local progression = core.economy
    if current and progression and xp > 0 then
        local startXp = math.max(current.xp - xp, 0)
        local level = progression.levelOf(startXp)
        callAll(movies, 'ADD_REP_POINTS_AND_RANK_BAR_TO_WALL', xp, math.floor(startXp),
            progression.levelFloor(level), progression.levelFloor(level + 1), level, level + 1, tostring(level), tostring(level + 1))
    end

    if money > 0 then
        callAll(movies, 'ADD_CASH_TO_WALL', money, 0)
    end

    callAll(movies, 'ADD_BACKGROUND_TO_WALL', BACKGROUND_ALPHA, BACKGROUND_SHARD)
end

---@param payload ClientPayload.GameResult
local function show(payload)
    if showing then return end
    showing = true

    local game = lib.cache.game
    local winners = payload.extensions?.winners
    -- Sumo already celebrates each round in the fighter's colour.
    if game and game.group ~= 'ffa' and game.group ~= 'sumo' and winners and payload.outcome ~= 'draw' then
        for i = 1, #winners do
            local player = GetPlayerFromServerId(winners[i])
            if player ~= -1 then
                local ped = GetPlayerPed(player)
                if ped ~= 0 then
                    effects.burst('confetti', GetEntityCoords(ped) + vec3(0.0, 0.0, 1.5))
                end
            end
        end
    end

    local won = payload.outcome == 'won'
    local effect = won and 'MP_Celeb_Win' or 'MP_Celeb_Lose'
    AnimpostfxPlay(effect, 0, true)

    local main = scaleform.request('MP_CELEBRATION')
    local background = scaleform.request('MP_CELEBRATION_BG')
    local foreground = scaleform.request('MP_CELEBRATION_FG')
    if not (main and background and foreground) then
        AnimpostfxStop(effect)
        showing = false
        return
    end

    local movies = { main, background, foreground }
    scaleform.call(main, 'CREATE_STAT_WALL', WALL, 'HUD_COLOUR_BLUE')
    scaleform.call(foreground, 'CREATE_STAT_WALL', WALL, 'HUD_COLOUR_RED')
    scaleform.call(background, 'CREATE_STAT_WALL', WALL, 'HUD_COLOUR_BLACK')
    fillWall(movies, payload)

    local duration = scaleform.callForInt(main, 'GET_TOTAL_WALL_DURATION') or FALLBACK_DURATION
    callAll(movies, 'SHOW_STAT_WALL')
    sounds.play('flash')
    sounds.play(payload.outcome == 'won' and 'winner' or 'loser')
    if won then
        effects.burst('firework', GetEntityCoords(lib.cache.ped) + vec3(0.0, 0.0, FIREWORK_HEIGHT))
    end

    local endsAt = GetGameTimer() + duration + END_PADDING
    while GetGameTimer() < endsAt and not IsScreenFadingOut() and not IsScreenFadedOut() do
        DisableAllControlActions(0)
        HideHudAndRadarThisFrame()
        DrawScaleformMovieFullscreenMasked(background, foreground, 255, 255, 255, 255)
        DrawScaleformMovieFullscreen(main, 255, 255, 255, 255, 0)
        Wait(0)
    end

    callAll(movies, 'CLEANUP')
    for i = 1, #movies do
        SetScaleformMovieAsNoLongerNeeded(movies[i])
    end

    AnimpostfxStop(effect)
    AnimpostfxPlay(won and 'MP_Celeb_Win_Out' or 'MP_Celeb_Lose_Out', 0, false)
    showing = false
end

lib.onClient(lib.CLIENT_EVENT.GAME_RESULT, function(payload)
    CreateThread(function()
        show(payload)
    end)
end)
