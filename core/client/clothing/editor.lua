
local Config = require('core.config.client')
local Clothing = require('core.shared.clothing')

---@type PlayerAppearance?
local baseline
local dirty = false
local isSwappingModel = false

local function enterClothingMode()
    baseline = Clothing.CaptureAppearance(lib.cache.ped)
    dirty = false
end

local function saveAppearance()
    if not baseline or isSwappingModel or lib.cache.outfit or lib.cache.game then return end

    local playerPed = lib.cache.ped
    local appearance = Clothing.CaptureAppearance(playerPed)

    baseline = appearance
    dirty = false
    Clothing.CacheSavedAppearance(appearance)
    lib.emitServer(lib.SERVER_EVENT.SAVE_APPEARANCE, { appearance = appearance })
end

local LOAD_TIMEOUT <const> = Config.Spawn.loadTimeout

---@param modelName string
---@param restore? PlayerAppearance
local function swapModel(modelName, restore)
    local model = math.floor(joaat(modelName))
    if GetEntityModel(PlayerPedId()) == model then
        if restore then Clothing.ApplyAppearance(restore, PlayerPedId()) end
        return
    end

    local session = baseline
    isSwappingModel = true
    CreateThread(function()
        RequestModel(model)
        local timeout = GetGameTimer() + LOAD_TIMEOUT
        while session == baseline and not HasModelLoaded(model) and GetGameTimer() < timeout do
            Wait(50)
        end

        if session == baseline and HasModelLoaded(model) and not lib.cache.game and not lib.cache.outfit then
            SetPlayerModel(lib.cache.playerId, model)
            local ped = PlayerPedId()
            lib.cache.set('ped', ped)
            SetPedDefaultComponentVariation(ped)
            if restore then
                Clothing.ApplyAppearance(restore, ped)
            else
                Clothing.SetFaceBlend(ped, Clothing.SanitizeFaceBlend(nil))
            end
        end
        SetModelAsNoLongerNeeded(model)
        isSwappingModel = false
    end)
end

local function exitClothingMode()
    local restore = baseline
    baseline = nil
    if not restore or not dirty or lib.cache.game or lib.cache.outfit then return end
    dirty = false
    swapModel(restore.model or Clothing.Models[1], restore)
end

---@class ClothingSlot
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
---@return ClothingSlot, ClothingSlot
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
        label = lib.locale('clothing.colour_of', label),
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
---@return ClothingSlot, ClothingSlot
local function propRows(label, propId)
    return {
        label = label,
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
        label = lib.locale('clothing.colour_of', label),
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
---@return ClothingSlot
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
---@return ClothingSlot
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

---@type ClothingSlot[]
local SLOT_ROWS <const> = {}
---@param ... ClothingSlot
local function addRows(...)
    for _, row in ipairs({ ... }) do
        SLOT_ROWS[#SLOT_ROWS + 1] = row
    end
end

addRows({
    label = lib.locale('clothing.slots.gender'),
    read = function()
        return GetEntityModel(lib.cache.ped) == `mp_f_freemode_01` and 1 or 0, 0, 1
    end,
    write = function(value)
        swapModel(Clothing.Models[math.floor(value) + 1])
    end,
    format = function(value)
        return lib.locale(value == 1 and 'clothing.female' or 'clothing.male')
    end,
})
addRows(componentRows(lib.locale('clothing.slots.hair'), Clothing.Components.HAIR))
SLOT_ROWS[#SLOT_ROWS] = nil
addRows(hairColorRow(lib.locale('clothing.slots.hair_colour'), false), hairColorRow(lib.locale('clothing.slots.hair_highlights'), true))
addRows(faceRow(lib.locale('clothing.slots.mother'), 'shapeFirst', false), faceRow(lib.locale('clothing.slots.father'), 'shapeSecond', false), faceRow(lib.locale('clothing.slots.resemblance'), 'shapeMix', true))
addRows(faceRow(lib.locale('clothing.slots.mother_skin'), 'skinFirst', false), faceRow(lib.locale('clothing.slots.father_skin'), 'skinSecond', false), faceRow(lib.locale('clothing.slots.skin_mix'), 'skinMix', true))
addRows(componentRows(lib.locale('clothing.slots.top'), Clothing.Components.TOPS))
addRows(componentRows(lib.locale('clothing.slots.undershirt'), Clothing.Components.UNDERSHIRT))
addRows(componentRows(lib.locale('clothing.slots.arms'), Clothing.Components.TORSO))
addRows(componentRows(lib.locale('clothing.slots.legs'), Clothing.Components.LEGS))
addRows(componentRows(lib.locale('clothing.slots.shoes'), Clothing.Components.SHOES))
addRows(propRows(lib.locale('clothing.slots.hat'), Clothing.Props.HATS))
addRows(propRows(lib.locale('clothing.slots.glasses'), Clothing.Props.GLASSES))

---@param row ClothingSlot
---@param steps integer
local function changeRow(row, steps)
    if isSwappingModel then return end
    dirty = baseline ~= nil
    local value, min, max = row.read()
    local step = row.step or 1
    if step == 1 then
        row.write(wrap(value + steps, min, max))
        return
    end

    row.write(math.max(min, math.min(max, value + steps * step)))
end

core.clothing = {
    ---@return boolean
    canEdit = function()
        return lib.cache.game == nil and not lib.cache.outfit and not baseline and not isSwappingModel
    end,
    startEditing = enterClothingMode,
    stopEditing = exitClothingMode,
    save = saveAppearance,
    ---@type ClothingSlot[]
    slots = SLOT_ROWS,
    change = changeRow,
}
