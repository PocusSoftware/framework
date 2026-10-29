-- TEMP: a bare native menu for hair, face and clothes while the skin menu has no UI, also used to
-- build gamemode outfits with `outfitdump`. Opens from F7 in the clothing zone (with Save) or with
-- `outfitmenu` in F8, where nothing is saved and respawning restores the saved appearance.
-- Up/Down picks a row, Left/Right changes it (Shift: 10 at a time), Enter runs Save, Dump or Close,
-- Backspace closes.

local sounds = require('client.ui.sounds')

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
---@field kind 'value' | 'save' | 'dump' | 'close'
---@field read (fun(): number, number, number)? current value, min and max
---@field write fun(value: number)?
---@field step number? defaults to 1
---@field format (fun(value: number, max: number): string)?

---@param value number
---@param min number
---@param max number
---@return number
local function wrap(value, min, max)
    if max < min then return min end
    return (value - min) % (max - min + 1) + min
end

---@param value number
---@param max number
---@return string
local function ofMax(value, max)
    return ('%d / %d'):format(value, max)
end

---@param value number
---@return string
local function percent(value)
    return ('%d%%'):format(math.floor(value * 100 + 0.5))
end

---@param label string
---@param componentId integer
---@return OutfitMenuRow, OutfitMenuRow
local function componentRows(label, componentId)
    local function drawableOf(ped)
        return GetPedDrawableVariation(ped, componentId)
    end

    return {
        label = label,
        kind = 'value',
        read = function()
            local ped = lib.cache.ped
            return drawableOf(ped), 0, math.floor(Clothing.GetDrawableCount(componentId, ped)) - 1
        end,
        write = function(drawable)
            local ped = lib.cache.ped
            Clothing.ApplyComponent(ped, componentId, Clothing.GetComponentFromGlobal(componentId, math.floor(drawable), 0, 0, ped))
        end,
        format = ofMax,
    }, {
        label = label .. ' colour',
        kind = 'value',
        read = function()
            local ped = lib.cache.ped
            local drawable = drawableOf(ped)
            return GetPedTextureVariation(ped, componentId), 0, math.floor(Clothing.GetTextureCount(componentId, drawable, ped)) - 1
        end,
        write = function(texture)
            local ped = lib.cache.ped
            Clothing.ApplyComponent(ped, componentId, Clothing.GetComponentFromGlobal(componentId, drawableOf(ped), math.floor(texture), 0, ped))
        end,
        format = ofMax,
    }
end

---@param label string
---@param propId integer
---@return OutfitMenuRow, OutfitMenuRow
local function propRows(label, propId)
    return {
        label = label,
        kind = 'value',
        -- Props can be taken off, which is drawable -1.
        read = function()
            local ped = lib.cache.ped
            return GetPedPropIndex(ped, propId), -1, math.floor(Clothing.GetPropDrawableCount(propId, ped)) - 1
        end,
        write = function(drawable)
            local ped = lib.cache.ped
            Clothing.ApplyProp(ped, propId, Clothing.GetPropFromGlobal(propId, math.floor(drawable), 0, ped))
        end,
        format = ofMax,
    }, {
        label = label .. ' colour',
        kind = 'value',
        read = function()
            local ped = lib.cache.ped
            local drawable = GetPedPropIndex(ped, propId)
            local textures = drawable >= 0 and math.floor(Clothing.GetPropTextureCount(propId, drawable, ped)) or 1
            return math.max(GetPedPropTextureIndex(ped, propId), 0), 0, textures - 1
        end,
        write = function(texture)
            local ped = lib.cache.ped
            local drawable = GetPedPropIndex(ped, propId)
            if drawable < 0 then return end
            Clothing.ApplyProp(ped, propId, Clothing.GetPropFromGlobal(propId, drawable, math.floor(texture), ped))
        end,
        format = ofMax,
    }
end

---@param label string
---@param highlight boolean
---@return OutfitMenuRow
local function hairColorRow(label, highlight)
    return {
        label = label,
        kind = 'value',
        read = function()
            local ped = lib.cache.ped
            local value = highlight and GetPedHairHighlightColor(ped) or GetPedHairColor(ped)
            return value, 0, GetNumHairColors() - 1
        end,
        write = function(value)
            local ped = lib.cache.ped
            local color, highlights = GetPedHairColor(ped), GetPedHairHighlightColor(ped)
            if highlight then highlights = value else color = value end
            SetPedHairColor(ped, math.floor(color), math.floor(highlights))
        end,
        format = ofMax,
    }
end

---@param label string
---@param key string field of `FaceBlend`
---@param isMix boolean
---@return OutfitMenuRow
local function faceRow(label, key, isMix)
    return {
        label = label,
        kind = 'value',
        step = isMix and 0.1 or 1,
        read = function()
            return Clothing.GetFaceBlend()[key], 0, isMix and 1.0 or Clothing.FACE_COUNT - 1
        end,
        write = function(value)
            local blend = Clothing.GetFaceBlend()
            blend[key] = value
            Clothing.SetFaceBlend(lib.cache.ped, blend)
        end,
        format = isMix and percent or ofMax,
    }
end

---@type OutfitMenuRow[]
local SLOT_ROWS <const> = {}
local function addRows(...)
    for _, row in ipairs({ ... }) do
        SLOT_ROWS[#SLOT_ROWS + 1] = row
    end
end

addRows(componentRows('Hair', Clothing.Components.HAIR))
SLOT_ROWS[#SLOT_ROWS] = nil -- hair has no texture worth picking, its colour rows follow
addRows(hairColorRow('Hair colour', false), hairColorRow('Hair highlights', true))
addRows(faceRow('Mother', 'shapeFirst', false), faceRow('Father', 'shapeSecond', false), faceRow('Resemblance', 'shapeMix', true))
addRows(faceRow('Mother skin', 'skinFirst', false), faceRow('Father skin', 'skinSecond', false), faceRow('Skin mix', 'skinMix', true))
addRows(componentRows('Top', Clothing.Components.TOPS))
addRows(componentRows('Undershirt', Clothing.Components.UNDERSHIRT))
addRows(componentRows('Arms', Clothing.Components.TORSO))
addRows(componentRows('Legs', Clothing.Components.LEGS))
addRows(componentRows('Shoes', Clothing.Components.SHOES))
addRows(propRows('Hat', Clothing.Props.HATS))
addRows(propRows('Glasses', Clothing.Props.GLASSES))

---@class OutfitMenuOptions
---@field onSave fun()? adds a Save row
---@field onClose fun()?

local isOpen = false
local selected = 1
---@type OutfitMenuRow[]
local ROWS = SLOT_ROWS
---@type OutfitMenuOptions
local current = {}

---@param row OutfitMenuRow
---@param steps integer
local function changeRow(row, steps)
    if row.kind ~= 'value' then return end

    local value, min, max = row.read()
    local step = row.step or 1
    if step == 1 then
        row.write(wrap(value + steps, min, max))
        return
    end

    -- Fractional rows clamp instead of wrapping.
    row.write(math.max(min, math.min(max, value + steps * step)))
end

---@param row OutfitMenuRow
---@return string
local function rowValue(row)
    if row.kind ~= 'value' then return '' end

    local value, _, max = row.read()
    return row.format(value, max)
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
    drawText(current.onSave and 'Appearance' or 'Outfit (not saved)', left + 0.005, MENU_Y - ROW_HEIGHT * 1.45)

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
        sounds.play('navUpDown')
    elseif IsDisabledControlJustPressed(0, INPUT_FRONTEND_DOWN) then
        selected = wrap(selected + 1, 1, #ROWS)
        sounds.play('navUpDown')
    end

    local row = ROWS[selected]
    local step = horizontalStep()
    if step ~= 0 then
        changeRow(row, step)
        sounds.play('navLeftRight')
    end

    if IsDisabledControlJustPressed(0, INPUT_FRONTEND_CANCEL) then
        sounds.play('back')
        isOpen = false
    elseif IsDisabledControlJustPressed(0, INPUT_FRONTEND_ACCEPT) then
        sounds.play('select')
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

return {
    open = open,
}
