
local Config = require('core.config.client')
local Clothing = require('core.shared.clothing')

local isInClothingMenu = false
local originalPosition = nil
local clothingCamera = nil

---@param heightOffset number|nil
local function createClothingCamera(heightOffset)
    local playerPed = lib.cache.ped
    local coords = GetEntityCoords(playerPed)

    heightOffset = heightOffset or 0.5

    local camCoords = GetOffsetFromEntityInWorldCoords(playerPed, 0.0, 2.0,
        heightOffset)

    clothingCamera = CreateCam('DEFAULT_SCRIPTED_CAMERA', true)
    SetCamCoord(clothingCamera, camCoords.x, camCoords.y, camCoords.z)
    PointCamAtCoord(clothingCamera, coords.x, coords.y, coords.z + heightOffset)
    SetCamActive(clothingCamera, true)
    RenderScriptCams(true, false, 0, true, false)
end

local function destroyClothingCamera()
    if clothingCamera then
        SetCamActive(clothingCamera, false)
        RenderScriptCams(false, false, 0, true, false)
        DestroyCam(clothingCamera, false)
        clothingCamera = nil
    end
end

local IK_PART_HEAD <const> = 1
local IK_HEAD_LOOK_BONE <const> = 12844

local function holdPedStill()
    if not isInClothingMenu then return false end

    local playerPed = lib.cache.ped
    SetIkTarget(playerPed, IK_PART_HEAD, playerPed, IK_HEAD_LOOK_BONE, 0.0, 0.0, 0.0, 0, -1, -1)
    ForcePedMotionState(playerPed, `MotionState_None`, false, 1, true)
end

---@type TickTask?
local stillTask

local function suppressPedIdleMovement()
    if stillTask and not stillTask.stopped then return end
    stillTask = lib.tick.add(holdPedStill)
end

local function enterClothingMode()
    local playerPed = lib.cache.ped
    originalPosition = GetEntityCoords(playerPed)

    lib.emitServer(lib.SERVER_EVENT.SET_CUSTOM_BUCKET, { bucket = lib.cache.serverId + 10 })
    SetEntityCoords(playerPed, Config.ClothingMenu.coords.x, Config.ClothingMenu.coords.y, Config.ClothingMenu.coords.z, false, false, false, true)
    SetEntityHeading(playerPed, Config.ClothingMenu.coords.w)

    SetEntityAlpha(playerPed, 255, false)
    FreezeEntityPosition(playerPed, true)
    SetPlayerControl(lib.cache.playerId, false, 0)

    createClothingCamera(0.5)
    isInClothingMenu = true
    suppressPedIdleMovement()
end

local function exitClothingMode()
    local playerPed = lib.cache.ped
    destroyClothingCamera()
    SetEntityAlpha(playerPed, 255, false)
    FreezeEntityPosition(playerPed, false)
    SetPlayerControl(lib.cache.playerId, true, 0)
    SetIkTarget(playerPed, IK_PART_HEAD, 0, -1, 0.0, 0.0, 0.0, 0, -1, -1)

    if originalPosition then
        SetEntityCoords(playerPed, originalPosition.x, originalPosition.y,
            originalPosition.z, false, false, false, true)
    end

    lib.emitServer(lib.SERVER_EVENT.SET_CUSTOM_BUCKET, { bucket = 0 })
    isInClothingMenu = false
    originalPosition = nil
end

local function saveAppearance()
    if lib.cache.outfit then return end

    local playerPed = lib.cache.ped
    local appearance = Clothing.CaptureAppearance(playerPed)

    Clothing.CacheSavedAppearance(appearance)
    lib.emitServer(lib.SERVER_EVENT.SAVE_APPEARANCE, { appearance = appearance })
end

local LOAD_TIMEOUT <const> = Config.Spawn.loadTimeout
local isSwappingModel = false

---@param modelName string
local function swapModel(modelName)
    if isSwappingModel then return end
    local model <const> = math.floor(joaat(modelName))
    if GetEntityModel(lib.cache.ped) == model then return end
    isSwappingModel = true

    CreateThread(function()
        RequestModel(model)
        local timeout = GetGameTimer() + LOAD_TIMEOUT
        while not HasModelLoaded(model) and GetGameTimer() < timeout do
            Wait(50)
        end

        if HasModelLoaded(model) then
            SetPlayerModel(lib.cache.playerId, model)
            SetModelAsNoLongerNeeded(model)

            -- the cache polls every 100ms, read the new ped directly and push it in
            local ped = PlayerPedId()
            while GetEntityModel(ped) ~= model and GetGameTimer() < timeout do
                Wait(50)
                ped = PlayerPedId()
            end
            lib.cache.set('ped', ped)

            local at = Config.ClothingMenu.coords
            SetPedDefaultComponentVariation(ped)
            Clothing.SetFaceBlend(ped, Clothing.SanitizeFaceBlend(nil))
            SetEntityCoords(ped, at.x, at.y, at.z, false, false, false, true)
            SetEntityHeading(ped, at.w)
            SetEntityAlpha(ped, 255, false)
            FreezeEntityPosition(ped, true)
            SetPlayerControl(lib.cache.playerId, false, 0)
        end

        isSwappingModel = false
    end)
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
        return lib.cache.game == nil and not isInClothingMenu
    end,
    startEditing = enterClothingMode,
    stopEditing = exitClothingMode,
    save = saveAppearance,
    ---@type ClothingSlot[]
    slots = SLOT_ROWS,
    change = changeRow,
}
