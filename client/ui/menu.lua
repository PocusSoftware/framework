--- A native menu in the outfit menu's style: a title bar, then rows with their value on the
--- right. Up/Down picks a row, Left/Right changes it, Enter selects it, Backspace closes.

local sounds = require('client.ui.sounds')

local INPUT_FRONTEND_UP <const> = 172
local INPUT_FRONTEND_DOWN <const> = 173
local INPUT_FRONTEND_LEFT <const> = 174
local INPUT_FRONTEND_RIGHT <const> = 175
local INPUT_FRONTEND_ACCEPT <const> = 191
local INPUT_FRONTEND_CANCEL <const> = 194

local MENU_X <const> = 0.14
local MENU_Y <const> = 0.15
local MENU_WIDTH <const> = 0.24
local ROW_HEIGHT <const> = 0.03
local TEXT_SCALE <const> = 0.3

---@class MenuRow
---@field label string
---@field value (fun(): string)? shown on the right
---@field change fun(step: integer)? Left/Right, step is -1 or 1
---@field select fun()? Enter

---@class MenuOptions
---@field title string
---@field rows MenuRow[]
---@field onClose fun()?

local isOpen = false

---@param text string
---@param x number
---@param y number
---@param rightAligned boolean?
local function drawText(text, x, y, rightAligned)
    SetTextFont(0)
    SetTextScale(TEXT_SCALE, TEXT_SCALE)
    SetTextColour(255, 255, 255, 255)
    if rightAligned then
        SetTextRightJustify(true)
        SetTextWrap(0.0, x)
    end
    BeginTextCommandDisplayText('STRING')
    AddTextComponentSubstringPlayerName(text)
    EndTextCommandDisplayText(x, y)
end

---@param options MenuOptions
---@param selected integer
local function draw(options, selected)
    local left = MENU_X - MENU_WIDTH / 2
    DrawRect(MENU_X, MENU_Y - ROW_HEIGHT, MENU_WIDTH, ROW_HEIGHT, 20, 20, 20, 230)
    drawText(options.title, left + 0.005, MENU_Y - ROW_HEIGHT * 1.45)

    for i = 1, #options.rows do
        local row = options.rows[i]
        local y = MENU_Y + (i - 1) * ROW_HEIGHT
        local shade = i == selected and 90 or 0
        DrawRect(MENU_X, y, MENU_WIDTH, ROW_HEIGHT, shade, shade, shade, 200)
        drawText(row.label, left + 0.005, y - ROW_HEIGHT * 0.45)
        if row.value then
            drawText(row.value(), MENU_X + MENU_WIDTH / 2 - 0.005, y - ROW_HEIGHT * 0.45, true)
        end
    end
end

---@param options MenuOptions
---@param selected integer
---@return integer selected
local function handleInput(options, selected)
    local count = #options.rows
    if IsDisabledControlJustPressed(0, INPUT_FRONTEND_UP) then
        sounds.play('navUpDown')
        return (selected - 2) % count + 1
    elseif IsDisabledControlJustPressed(0, INPUT_FRONTEND_DOWN) then
        sounds.play('navUpDown')
        return selected % count + 1
    end

    local row = options.rows[selected]
    local step = IsDisabledControlJustPressed(0, INPUT_FRONTEND_RIGHT) and 1 or IsDisabledControlJustPressed(0, INPUT_FRONTEND_LEFT) and -1 or 0
    if step ~= 0 and row.change then
        sounds.play('navLeftRight')
        row.change(step)
    end

    if IsDisabledControlJustPressed(0, INPUT_FRONTEND_CANCEL) then
        sounds.play('back')
        isOpen = false
    elseif IsDisabledControlJustPressed(0, INPUT_FRONTEND_ACCEPT) and row.select then
        sounds.play('select')
        row.select()
    end
    return selected
end

---@param options MenuOptions
local function open(options)
    if isOpen then return end
    isOpen = true

    CreateThread(function()
        local selected = 1
        while isOpen do
            DisableAllControlActions(0)
            selected = handleInput(options, selected)
            draw(options, selected)
            Wait(0)
        end

        if options.onClose then
            options.onClose()
        end
    end)
end

local function close()
    isOpen = false
end

---@return boolean
local function opened()
    return isOpen
end

return {
    open = open,
    close = close,
    isOpen = opened,
}
