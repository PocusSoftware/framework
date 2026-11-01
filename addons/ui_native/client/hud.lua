--- GTA's own HUD pieces, drawn the way GTA Online draws them: timer bars at the bottom right,
--- progress bars in the same style, the big centred "shard" messages, the midsized round messages, instructional buttons, help
--- text and feed tickers.

local scaleform = require('addons.ui_native.client.scaleform')
local sounds = require('addons.ui_native.client.sounds')

local TIMERBAR_DICT <const> = 'timerbars'
local TIMERBAR_SPRITE <const> = 'all_black_bg'
local TIMERBAR_X <const> = 0.917
local TIMERBAR_BOTTOM <const> = 0.965
local TIMERBAR_WIDTH <const> = 0.165
local TIMERBAR_HEIGHT <const> = 0.035
local TIMERBAR_GAP <const> = 0.038
local TIMERBAR_BUTTONS_OFFSET <const> = 0.045 -- timer bars move up while instructional buttons show
local PROGRESS_X <const> = 0.96 -- the bar sits where a timer bar's value is
local PROGRESS_WIDTH <const> = 0.069
local PROGRESS_HEIGHT <const> = 0.011
local PROGRESS_RGB <const> = { 240, 240, 240 }
local SHARD_MOVIE <const> = 'MP_BIG_MESSAGE_FREEMODE'
local MIDSIZED_MOVIE <const> = 'MIDSIZED_MESSAGE'
local BUTTONS_MOVIE <const> = 'INSTRUCTIONAL_BUTTONS'
local SHARD_OUT_TIME <const> = 750
local BUTTON_PAD <const> = 2

local buttonsFrame = -2
local timerBarsLoaded = false
local barsFrame = -2
local barsTop = 0 -- highest timer bar index drawn in `barsFrame`

---@return boolean
local function loadTimerBars()
    if timerBarsLoaded then return true end
    timerBarsLoaded = HasStreamedTextureDictLoaded(TIMERBAR_DICT)
    if not timerBarsLoaded then
        RequestStreamedTextureDict(TIMERBAR_DICT, false)
    end
    return timerBarsLoaded
end

---@param text string
---@param x number right edge
---@param y number
---@param scale number
---@param rgb integer[]?
local function drawRightText(text, x, y, scale, rgb)
    -- Every draw resets the text settings to font 0 in white, only what differs is set.
    SetTextScale(scale, scale)
    if rgb then
        SetTextColour(rgb[1], rgb[2], rgb[3], 255)
    end
    SetTextJustification(2)
    SetTextWrap(0.0, x)
    BeginTextCommandDisplayText('STRING')
    AddTextComponentSubstringPlayerName(text)
    EndTextCommandDisplayText(x, y)
end

---@param index integer
---@param frame integer `GetFrameCount()` of this frame
---@return number? y of that bar this frame, nil while the sprite loads
local function timerBarY(index, frame)
    if not timerBarsLoaded and not loadTimerBars() then return nil end

    local bottom = frame - buttonsFrame <= 1 and TIMERBAR_BOTTOM - TIMERBAR_BUTTONS_OFFSET or TIMERBAR_BOTTOM
    local y = bottom - (index - 1) * TIMERBAR_GAP
    DrawSprite(TIMERBAR_DICT, TIMERBAR_SPRITE, TIMERBAR_X, y, TIMERBAR_WIDTH, TIMERBAR_HEIGHT, 0.0, 255, 255, 255, 160)
    return y
end

--- Draws one timer bar for this frame. Index 1 is the lowest bar.
---@param index integer
---@param title string
---@param value string
---@param rgb integer[]? colour of the value
local function timerBar(index, title, value, rgb)
    local frame = GetFrameCount()
    if frame ~= barsFrame then
        barsFrame, barsTop = frame, 0
    end
    if index > barsTop then barsTop = index end

    local y = timerBarY(index, frame)
    if y == nil then return end
    drawRightText(title, TIMERBAR_X - 0.005, y - 0.011, 0.3)
    drawRightText(value, TIMERBAR_X + TIMERBAR_WIDTH / 2 - 0.005, y - 0.0175, 0.425, rgb)
end

--- Draws a timer bar with a filling bar for this frame, above the timer bars drawn this or the
--- last frame, like GTA Online's capture and hacking progress.
---@param title string
---@param fraction number 0 to 1
---@param rgb integer[]? colour of the fill
local function progressBar(title, fraction, rgb)
    local frame = GetFrameCount()
    local top = frame - barsFrame <= 1 and barsTop or 0
    local y = timerBarY(top + 1, frame)
    if y == nil then return end

    rgb = rgb or PROGRESS_RGB
    local left = PROGRESS_X - PROGRESS_WIDTH / 2
    local fill = PROGRESS_WIDTH * math.max(0.0, math.min(1.0, fraction))
    drawRightText(title, TIMERBAR_X - 0.005, y - 0.011, 0.3)
    DrawRect(PROGRESS_X, y, PROGRESS_WIDTH, PROGRESS_HEIGHT, rgb[1] // 3, rgb[2] // 3, rgb[3] // 3, 255)
    DrawRect(left + fill / 2, y, fill, PROGRESS_HEIGHT, rgb[1], rgb[2], rgb[3], 255)
end

local shardToken = 0

--- Plays a message movie for `duration` ms, a newer message replaces it. `setup` fills the
--- movie, `animateOut` lets it slide out before it is released.
---@param movieName string
---@param duration integer
---@param setup fun(movie: integer)
---@param animateOut (fun(movie: integer))?
local function playMessage(movieName, duration, setup, animateOut)
    shardToken += 1
    local token = shardToken

    CreateThread(function()
        local movie = scaleform.request(movieName)
        if movie == nil or shardToken ~= token then return end

        -- Messages sent along with a spawn wait until the screen fades back in.
        while (IsScreenFadedOut() or IsScreenFadingOut()) and shardToken == token do
            Wait(0)
        end

        setup(movie)

        local endsAt = GetGameTimer() + duration
        local outAt = animateOut and endsAt - SHARD_OUT_TIME
        while GetGameTimer() < endsAt and shardToken == token do
            if outAt and GetGameTimer() >= outAt then
                ---@cast animateOut -nil
                animateOut(movie)
                outAt = nil
            end
            DrawScaleformMovieFullscreen(movie, 255, 255, 255, 255, 0)
            Wait(0)
        end

        SetScaleformMovieAsNoLongerNeeded(movie)
    end)
end

--- Shows the big centred message GTA Online uses for round results, for `duration` ms.
---@param title string
---@param message string
---@param duration integer
local function shard(title, message, duration)
    playMessage(SHARD_MOVIE, duration, function(movie)
        scaleform.call(movie, 'SHOW_SHARD_CENTERED_MP_MESSAGE', title, message)
    end)
end

--- The red "WASTED" message, `message` says who did it.
---@param title string
---@param message string
---@param duration integer
local function wasted(title, message, duration)
    playMessage(SHARD_MOVIE, duration, function(movie)
        scaleform.call(movie, 'SHOW_SHARD_WASTED_MP_MESSAGE', title, message)
    end)
end

--- The coloured band across the screen GTA Online uses for rounds and goals.
---@param title string
---@param message string
---@param colour integer HUD colour id of the band
---@param duration integer
local function midsized(title, message, colour, duration)
    playMessage(MIDSIZED_MOVIE, duration, function(movie)
        scaleform.call(movie, 'SHOW_SHARD_MIDSIZED_MESSAGE', title, message, colour, false, false)
        sounds.play('banner')
    end, function(movie)
        scaleform.call(movie, 'SHARD_ANIM_OUT', colour, SHARD_OUT_TIME)
    end)
end

---@class InstructionalButton
---@field control integer
---@field label string

---@type integer?
local buttonsMovie
local buttonsLoading = false
local buttonsKey = ''
---@type InstructionalButton[]? the list drawn last, the same list again skips building its key
local lastButtons

--- Draws instructional buttons at the bottom right for this frame. The movie is only filled
--- again when the buttons change. Pass the same list every frame, a new one is compared by
--- its contents.
---@param buttons InstructionalButton[]
local function instructional(buttons)
    if buttonsMovie == nil then
        if not buttonsLoading then
            buttonsLoading = true
            CreateThread(function()
                buttonsMovie = scaleform.request(BUTTONS_MOVIE)
                buttonsLoading = false
            end)
        end
        return
    end

    local movie = buttonsMovie
    local key = buttonsKey
    if buttons ~= lastButtons then
        lastButtons = buttons
        local parts = {}
        for i = 1, #buttons do
            parts[i] = ('%d:%s'):format(buttons[i].control, buttons[i].label)
        end
        key = table.concat(parts, '|')
    end

    if key ~= buttonsKey then
        buttonsKey = key
        scaleform.call(movie, 'CLEAR_ALL')
        -- Slot 0 is drawn rightmost, list the buttons left to right.
        for i = #buttons, 1, -1 do
            local button = buttons[i]
            BeginScaleformMovieMethod(movie, 'SET_DATA_SLOT')
            ScaleformMovieMethodAddParamInt(#buttons - i)
            ScaleformMovieMethodAddParamPlayerNameString(GetControlInstructionalButton(BUTTON_PAD, button.control, true))
            BeginTextCommandScaleformString('STRING')
            AddTextComponentSubstringPlayerName(button.label)
            EndTextCommandScaleformString()
            EndScaleformMovieMethod()
        end
        scaleform.call(movie, 'SET_BACKGROUND_COLOUR', 0, 0, 0, 80)
        scaleform.call(movie, 'DRAW_INSTRUCTIONAL_BUTTONS', -1)
    end

    DrawScaleformMovieFullscreen(movie, 255, 255, 255, 255, 0)
    buttonsFrame = GetFrameCount()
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
    progressBar = progressBar,
    shard = shard,
    wasted = wasted,
    midsized = midsized,
    instructional = instructional,
    helpText = helpText,
    feed = feed,
}
