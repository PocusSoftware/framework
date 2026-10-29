--- The GTA Online player card at the top left: rank, name, mugshot and what the mode counts,
--- in team or player colours.

local scaleform = require('client.ui.scaleform')

local CARD_X <const> = 0.122
local CARD_Y <const> = 0.3
local CARD_WIDTH <const> = 0.28
local CARD_HEIGHT <const> = 0.6
local RANK_ICON <const> = 65 -- RANK_FREEMODE
local JOB_POINTS_TEXT <const> = 0
local JOB_POINTS_NONE <const> = 2
local HEADSHOT_TIMEOUT <const> = 1000

---@type integer?
local movie
---@type table<integer, integer> server id -> headshot handle
local headshots = {}
local visibleUntil = 0
local refreshing = false

local function releaseHeadshots()
    for serverId, handle in pairs(headshots) do
        UnregisterPedheadshot(handle)
        headshots[serverId] = nil
    end
end

--- Mugshots of the players in scope, waited for together. Must run inside a thread.
---@param rows ScoreboardRow[]
---@return table<integer, string> server id -> texture dictionary
local function loadHeadshots(rows)
    for i = 1, #rows do
        local serverId = rows[i].serverId
        local player = GetPlayerFromServerId(serverId)
        if headshots[serverId] == nil and player ~= -1 then
            headshots[serverId] = RegisterPedheadshot(GetPlayerPed(player))
        end
    end

    local timeout = GetGameTimer() + HEADSHOT_TIMEOUT
    local textures = {}
    repeat
        local pending = false
        for serverId, handle in pairs(headshots) do
            if IsPedheadshotReady(handle) and IsPedheadshotValid(handle) then
                textures[serverId] = GetPedheadshotTxdString(handle)
            else
                pending = true
            end
        end
        if pending then Wait(50) end
    until not pending or GetGameTimer() >= timeout

    return textures
end

---@param title string
---@param rightText string
---@param rows ScoreboardRow[]
local function fill(title, rightText, rows)
    local card = movie --[[@as integer]]
    local textures = loadHeadshots(rows)

    scaleform.call(card, 'SET_DATA_SLOT_EMPTY')
    scaleform.call(card, 'SET_TITLE', title, rightText, 0)

    for i = 1, #rows do
        local row = rows[i]
        local texture = textures[row.serverId] or ''
        scaleform.call(card, 'SET_DATA_SLOT', i - 1, tostring(row.level), row.name, row.colour, RANK_ICON, '',
            row.text, '', row.text ~= '' and JOB_POINTS_TEXT or JOB_POINTS_NONE, texture, texture, 0)
    end

    scaleform.call(card, 'DISPLAY_VIEW')
end

--- Fetches the rows for the caller's game, or everyone online, and fills the card.
--- Must run inside a thread.
---@param rightText string? defaults to the player count
local function refresh(rightText)
    if refreshing then return end
    refreshing = true

    movie = movie or scaleform.request('MP_MM_CARD_FREEMODE')
    local data = movie and lib.callback.await(lib.CALLBACK.GET_SCOREBOARD)
    if data then
        fill(data.title, rightText or lib.locale('ui.players', #data.rows), data.rows)
    end

    refreshing = false
end

local function draw()
    if movie then
        DrawScaleformMovie(movie, CARD_X, CARD_Y, CARD_WIDTH, CARD_HEIGHT, 255, 255, 255, 255, 0)
    end
end

--- Shows the card for `duration` ms.
---@param duration integer
local function show(duration)
    local wasVisible = GetGameTimer() < visibleUntil
    visibleUntil = GetGameTimer() + duration
    if wasVisible then return end

    CreateThread(function()
        refresh()
        while GetGameTimer() < visibleUntil do
            draw()
            Wait(0)
        end
        releaseHeadshots()
    end)
end

return {
    show = show,
    refresh = refresh,
    draw = draw,
    releaseHeadshots = releaseHeadshots,
}
