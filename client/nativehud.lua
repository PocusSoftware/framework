--- GTA's own HUD pieces, drawn the way GTA Online draws them: timer bars at the bottom right,
--- the big centred "shard" message, help text and feed tickers.

local TIMERBAR_DICT <const> = 'timerbars'
local TIMERBAR_SPRITE <const> = 'all_black_bg'
local TIMERBAR_X <const> = 0.917
local TIMERBAR_BOTTOM <const> = 0.965
local TIMERBAR_WIDTH <const> = 0.165
local TIMERBAR_HEIGHT <const> = 0.035
local TIMERBAR_GAP <const> = 0.038
local SHARD_MOVIE <const> = 'MP_BIG_MESSAGE_FREEMODE'

local function loadTimerBars()
    if HasStreamedTextureDictLoaded(TIMERBAR_DICT) then return true end
    RequestStreamedTextureDict(TIMERBAR_DICT, false)
    return false
end

---@param text string
---@param x number right edge
---@param y number
---@param scale number
---@param rgb integer[]?
local function drawRightText(text, x, y, scale, rgb)
    local r, g, b = table.unpack(rgb or { 255, 255, 255 })
    SetTextFont(0)
    SetTextScale(scale, scale)
    SetTextColour(r, g, b, 255)
    SetTextJustification(2)
    SetTextWrap(0.0, x)
    BeginTextCommandDisplayText('STRING')
    AddTextComponentSubstringPlayerName(text)
    EndTextCommandDisplayText(x, y)
end

--- Draws one timer bar for this frame. Index 1 is the lowest bar.
---@param index integer
---@param title string
---@param value string
---@param rgb integer[]? colour of the value
local function timerBar(index, title, value, rgb)
    if not loadTimerBars() then return end

    local y = TIMERBAR_BOTTOM - (index - 1) * TIMERBAR_GAP
    DrawSprite(TIMERBAR_DICT, TIMERBAR_SPRITE, TIMERBAR_X, y, TIMERBAR_WIDTH, TIMERBAR_HEIGHT, 0.0, 255, 255, 255, 160)
    drawRightText(title, TIMERBAR_X - 0.005, y - 0.011, 0.3)
    drawRightText(value, TIMERBAR_X + TIMERBAR_WIDTH / 2 - 0.005, y - 0.0175, 0.425, rgb)
end

local shardToken = 0

--- Shows the big centred message GTA Online uses for round results, for `duration` ms.
---@param title string
---@param message string
---@param duration integer
local function shard(title, message, duration)
    shardToken += 1
    local token = shardToken

    CreateThread(function()
        local movie = RequestScaleformMovie(SHARD_MOVIE)
        local timeout = GetGameTimer() + 2000
        while not HasScaleformMovieLoaded(movie) and GetGameTimer() < timeout do
            Wait(0)
        end
        if not HasScaleformMovieLoaded(movie) then return end

        BeginScaleformMovieMethod(movie, 'SHOW_SHARD_CENTERED_MP_MESSAGE')
        ScaleformMovieMethodAddParamTextureNameString(title)
        ScaleformMovieMethodAddParamTextureNameString(message)
        EndScaleformMovieMethod()

        local endsAt = GetGameTimer() + duration
        while GetGameTimer() < endsAt and shardToken == token do
            DrawScaleformMovieFullscreen(movie, 255, 255, 255, 255, 0)
            Wait(0)
        end

        SetScaleformMovieAsNoLongerNeeded(movie)
    end)
end

--- Shows help text at the top left for this frame. `~INPUT_...~` tokens show the bound key.
---@param text string
local function helpText(text)
    BeginTextCommandDisplayHelp('STRING')
    AddTextComponentSubstringPlayerName(text)
    EndTextCommandDisplayHelp(0, false, false, -1)
end

--- Posts a ticker above the minimap.
---@param text string
local function feed(text)
    BeginTextCommandThefeedPost('STRING')
    AddTextComponentSubstringPlayerName(text)
    EndTextCommandThefeedPostTicker(false, false)
end

return {
    timerBar = timerBar,
    shard = shard,
    helpText = helpText,
    feed = feed,
}
