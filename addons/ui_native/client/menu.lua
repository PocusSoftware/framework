--- A native menu in the outfit menu's style: a title bar, then rows with their value on the
--- right. Up/Down picks a row, Left/Right changes it, Enter selects it. Opening a menu while
--- one is open shows it as a submenu, Backspace goes back to the one before or closes.

local sounds = require('addons.ui_native.client.sounds')

local INPUT_SPRINT <const> = 21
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
local REPEAT_DELAY <const> = 300
local REPEAT_INTERVAL <const> = 60

---@class MenuPage
---@field options MenuOptions
---@field selected integer

---@type MenuPage[] the shown menu last, the ones it was opened from before it
local pages = {}
local running = false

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

--- Leaves the shown menu for the one it was opened from, closes when there is none.
local function back()
    local page = table.remove(pages)
    if page and page.options.onClose then
        page.options.onClose()
    end
end

local repeatAt = 0

--- Left/Right as a step. Rows with a `fastStep` repeat while held and take Shift for big steps.
---@param row MenuRow
---@return integer
local function horizontalStep(row)
    local left = IsDisabledControlPressed(0, INPUT_FRONTEND_LEFT)
    if left == IsDisabledControlPressed(0, INPUT_FRONTEND_RIGHT) then return 0 end

    local justPressed = IsDisabledControlJustPressed(0, left and INPUT_FRONTEND_LEFT or INPUT_FRONTEND_RIGHT)
    if not row.fastStep then
        return justPressed and (left and -1 or 1) or 0
    end

    local now = GetGameTimer()
    if justPressed then
        repeatAt = now + REPEAT_DELAY
    elseif now < repeatAt then
        return 0
    else
        repeatAt = now + REPEAT_INTERVAL
    end

    local step = IsDisabledControlPressed(0, INPUT_SPRINT) and row.fastStep or 1
    return left and -step or step
end

---@param page MenuPage
local function handleInput(page)
    local options = page.options
    local count = #options.rows
    if IsDisabledControlJustPressed(0, INPUT_FRONTEND_UP) then
        sounds.play('navUpDown')
        page.selected = (page.selected - 2) % count + 1
        return
    elseif IsDisabledControlJustPressed(0, INPUT_FRONTEND_DOWN) then
        sounds.play('navUpDown')
        page.selected = page.selected % count + 1
        return
    end

    local row = options.rows[page.selected]
    local step = row.change and horizontalStep(row) or 0
    if step ~= 0 then
        sounds.play('navLeftRight')
        row.change(step)
    end

    if IsDisabledControlJustPressed(0, INPUT_FRONTEND_CANCEL) then
        sounds.play('back')
        back()
    elseif IsDisabledControlJustPressed(0, INPUT_FRONTEND_ACCEPT) and row.select then
        sounds.play('select')
        row.select()
    end
end

--- Shows `options`, as a submenu of the shown menu when one is open.
---@param options MenuOptions
local function open(options)
    pages[#pages + 1] = { options = options, selected = 1 }
    if running then return end
    running = true

    CreateThread(function()
        while #pages > 0 do
            DisableAllControlActions(0)
            handleInput(pages[#pages])
            -- The row picked may have opened a submenu or closed the menu.
            local page = pages[#pages]
            if page then
                draw(page.options, page.selected)
            end
            Wait(0)
        end
        running = false
    end)
end

--- Closes the menu with all the menus it was opened from.
local function close()
    while #pages > 0 do
        back()
    end
end

---@return boolean
local function opened()
    return #pages > 0
end

return {
    open = open,
    back = back,
    close = close,
    isOpen = opened,
}
