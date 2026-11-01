-- TEMP: a bare menu for hair, face and clothes while the skin menu has no UI, also used to build
-- gamemode outfits with `outfitdump`. Opens from F7 in the clothing zone (with Save) or with
-- `outfitmenu` in F8, where nothing is saved and respawning restores the saved appearance.
-- Shown by the UI pack's menu, Left/Right changes a row (Shift: 10 at a time).

local ui = lib.ui

local FAST_STEP <const> = 10

---@class OutfitMenuRow
---@field label string
---@field read fun(): number, number, number current value, min and max
---@field write fun(value: number)
---@field step number? defaults to 1
---@field format fun(value: number, max: number): string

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

---@param row OutfitMenuRow
---@param steps integer
local function changeRow(row, steps)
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
---@return MenuRow
local function menuRow(row)
    return {
        label = row.label,
        value = function()
            local value, _, max = row.read()
            return row.format(value, max)
        end,
        change = function(steps)
            changeRow(row, steps)
        end,
        fastStep = FAST_STEP,
    }
end

---@param options OutfitMenuOptions?
local function open(options)
    if ui.isMenuOpen() then return end
    options = options or {}

    local rows = {}
    for i = 1, #SLOT_ROWS do
        rows[i] = menuRow(SLOT_ROWS[i])
    end
    if options.onSave then
        rows[#rows + 1] = { label = 'Save', select = options.onSave }
    end
    rows[#rows + 1] = { label = 'Dump outfit to F8', select = function() ExecuteCommand('outfitdump') end }
    rows[#rows + 1] = { label = 'Close', select = function() ui.closeMenu() end }

    ui.openMenu({
        title = options.onSave and 'Appearance' or 'Outfit (not saved)',
        rows = rows,
        onClose = options.onClose,
    })

    -- Without a UI pack nothing opened, whoever opened it must not wait for a close.
    if not ui.isMenuOpen() and options.onClose then
        options.onClose()
    end
end

return {
    open = open,
}
