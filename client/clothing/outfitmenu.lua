-- TEMP: a bare native menu to try clothes on while the skin menu has no UI, mainly to build
-- gamemode outfits with `outfitdump`. Nothing is saved, respawning restores the saved appearance.
-- Opens from F7 in the clothing zone (with Save) or with `outfitmenu` in F8. Up/Down picks a row, Left/Right changes it (Shift: 10 at a time),
-- Enter runs Dump or Close, Backspace closes.

local INPUT_SPRINT <const> = 21
local INPUT_FRONTEND_UP <const> = 172
local INPUT_FRONTEND_DOWN <const> = 173
local INPUT_FRONTEND_LEFT <const> = 174
local INPUT_FRONTEND_RIGHT <const> = 175
local INPUT_FRONTEND_ACCEPT <const> = 191
local INPUT_FRONTEND_CANCEL <const> = 194

local REPEAT_DELAY <const> = 300
local REPEAT_INTERVAL <const> = 60
local FAST_STEP <const> = 10

local MENU_X <const> = 0.14
local MENU_Y <const> = 0.15
local MENU_WIDTH <const> = 0.24
local ROW_HEIGHT <const> = 0.03
local TEXT_SCALE <const> = 0.3

---@class OutfitMenuRow
---@field label string
---@field kind 'component' | 'prop' | 'save' | 'dump' | 'close'
---@field id integer?
---@field field 'drawable' | 'texture' | nil

---@type OutfitMenuRow[]
local SLOT_ROWS <const> = {}
for _, slot in ipairs({
    { label = 'Top', kind = 'component', id = Clothing.Components.TOPS },
    { label = 'Undershirt', kind = 'component', id = Clothing.Components.UNDERSHIRT },
    { label = 'Arms', kind = 'component', id = Clothing.Components.TORSO },
    { label = 'Legs', kind = 'component', id = Clothing.Components.LEGS },
    { label = 'Shoes', kind = 'component', id = Clothing.Components.SHOES },
    { label = 'Hat', kind = 'prop', id = Clothing.Props.HATS },
    { label = 'Glasses', kind = 'prop', id = Clothing.Props.GLASSES },
}) do
    SLOT_ROWS[#SLOT_ROWS + 1] = { label = slot.label, kind = slot.kind, id = slot.id, field = 'drawable' }
    SLOT_ROWS[#SLOT_ROWS + 1] = { label = slot.label .. ' colour', kind = slot.kind, id = slot.id, field = 'texture' }
end

---@class OutfitMenuOptions
---@field onSave fun()? adds a Save row
---@field onClose fun()?

local isOpen = false
local selected = 1
---@type OutfitMenuRow[]
local ROWS = SLOT_ROWS
---@type OutfitMenuOptions
local current = {}

--- Current drawable and texture of a slot, plus how many of each it can have.
---@param row OutfitMenuRow
---@return integer drawable, integer texture, integer drawables, integer textures
local function readSlot(row)
    local ped = lib.cache.ped
    local id = row.id --[[@as integer]]

    if row.kind == 'prop' then
        local drawable = GetPedPropIndex(ped, id)
        local textures = drawable >= 0 and Clothing.GetPropTextureCount(id, drawable, ped) or 0
        return drawable, math.max(GetPedPropTextureIndex(ped, id), 0), math.floor(Clothing.GetPropDrawableCount(id, ped)), math.floor(textures)
    end

    local drawable = GetPedDrawableVariation(ped, id)
    return drawable, GetPedTextureVariation(ped, id), math.floor(Clothing.GetDrawableCount(id, ped)), math.floor(Clothing.GetTextureCount(id, drawable, ped))
end

---@param row OutfitMenuRow
---@param drawable integer
---@param texture integer
local function writeSlot(row, drawable, texture)
    local ped = lib.cache.ped
    local id = row.id --[[@as integer]]

    if row.kind == 'prop' then
        Clothing.ApplyProp(ped, id, Clothing.GetPropFromGlobal(id, drawable, texture, ped))
    else
        Clothing.ApplyComponent(ped, id, Clothing.GetComponentFromGlobal(id, drawable, texture, 0, ped))
    end
end

---@param value integer
---@param min integer
---@param max integer
---@return integer
local function wrap(value, min, max)
    if max < min then return min end
    return (value - min) % (max - min + 1) + min
end

---@param row OutfitMenuRow
---@param step integer
local function changeRow(row, step)
    if row.kind ~= 'component' and row.kind ~= 'prop' then return end

    local drawable, texture, drawables, textures = readSlot(row)
    if row.field == 'texture' then
        writeSlot(row, drawable, wrap(texture + step, 0, textures - 1))
        return
    end

    -- Props can be taken off, which is drawable -1.
    local min = row.kind == 'prop' and -1 or 0
    writeSlot(row, wrap(drawable + step, min, drawables - 1), 0)
end

---@param row OutfitMenuRow
---@return string
local function rowValue(row)
    if row.kind ~= 'component' and row.kind ~= 'prop' then return '' end

    local drawable, texture, drawables, textures = readSlot(row)
    if row.field == 'texture' then
        return ('%d / %d'):format(texture, math.max(textures - 1, 0))
    end
    return ('%d / %d'):format(drawable, drawables - 1)
end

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

local function drawMenu()
    local left = MENU_X - MENU_WIDTH / 2
    DrawRect(MENU_X, MENU_Y - ROW_HEIGHT, MENU_WIDTH, ROW_HEIGHT, 20, 20, 20, 230)
    drawText('Outfit (not saved)', left + 0.005, MENU_Y - ROW_HEIGHT * 1.45)

    for i = 1, #ROWS do
        local row = ROWS[i]
        local y = MENU_Y + (i - 1) * ROW_HEIGHT
        local shade = i == selected and 90 or 0
        DrawRect(MENU_X, y, MENU_WIDTH, ROW_HEIGHT, shade, shade, shade, 200)
        drawText(row.label, left + 0.005, y - ROW_HEIGHT * 0.45)
        drawText(rowValue(row), MENU_X + MENU_WIDTH / 2 - 0.005, y - ROW_HEIGHT * 0.45, true)
    end
end

local repeatAt = 0

--- Left/Right as a step, repeating while held.
---@return integer
local function horizontalStep()
    local left = IsDisabledControlPressed(0, INPUT_FRONTEND_LEFT)
    local right = IsDisabledControlPressed(0, INPUT_FRONTEND_RIGHT)
    if left == right then return 0 end

    local now = GetGameTimer()
    local justPressed = IsDisabledControlJustPressed(0, left and INPUT_FRONTEND_LEFT or INPUT_FRONTEND_RIGHT)
    if justPressed then
        repeatAt = now + REPEAT_DELAY
    elseif now < repeatAt then
        return 0
    else
        repeatAt = now + REPEAT_INTERVAL
    end

    local step = IsDisabledControlPressed(0, INPUT_SPRINT) and FAST_STEP or 1
    return left and -step or step
end

local function handleInput()
    if IsDisabledControlJustPressed(0, INPUT_FRONTEND_UP) then
        selected = wrap(selected - 1, 1, #ROWS)
    elseif IsDisabledControlJustPressed(0, INPUT_FRONTEND_DOWN) then
        selected = wrap(selected + 1, 1, #ROWS)
    end

    local row = ROWS[selected]
    local step = horizontalStep()
    if step ~= 0 then
        changeRow(row, step)
    end

    if IsDisabledControlJustPressed(0, INPUT_FRONTEND_CANCEL) then
        isOpen = false
    elseif IsDisabledControlJustPressed(0, INPUT_FRONTEND_ACCEPT) then
        if row.kind == 'save' and current.onSave then
            current.onSave()
        elseif row.kind == 'dump' then
            ExecuteCommand('outfitdump')
        elseif row.kind == 'close' then
            isOpen = false
        end
    end
end

---@param options OutfitMenuOptions?
local function open(options)
    if isOpen then return end
    isOpen, selected, current = true, 1, options or {}

    ROWS = table.move(SLOT_ROWS, 1, #SLOT_ROWS, 1, {})
    if current.onSave then
        ROWS[#ROWS + 1] = { label = 'Save', kind = 'save' }
    end
    ROWS[#ROWS + 1] = { label = 'Dump outfit to F8', kind = 'dump' }
    ROWS[#ROWS + 1] = { label = 'Close', kind = 'close' }

    CreateThread(function()
        while isOpen do
            DisableAllControlActions(0)
            handleInput()
            drawMenu()
            Wait(0)
        end

        if current.onClose then
            current.onClose()
        end
    end)
end

RegisterCommand('outfitmenu', function()
    open()
end, false)

return {
    open = open,
}
