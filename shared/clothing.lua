Clothing = {}

---@class ClothingComponentVariation
---@field collection string
---@field drawable integer
---@field texture integer
---@field palette integer

---@class ClothingPropVariation
---@field collection string
---@field drawable integer
---@field texture integer

---@alias ClothingVariation ClothingComponentVariation|ClothingPropVariation
---@alias ClothingComponentInput integer|ClothingComponentVariation
---@alias ClothingPropInput integer|ClothingPropVariation

---@class ClothingComponentOption
---@field label integer
---@field value ClothingComponentVariation

---@class ClothingPropOption
---@field label integer|string
---@field value ClothingPropVariation

---@class FaceBlend
---@field shapeFirst integer mother's face, 0-45
---@field shapeSecond integer father's face, 0-45
---@field skinFirst integer mother's skin, 0-45
---@field skinSecond integer father's skin, 0-45
---@field shapeMix number 0 looks like the mother, 1 like the father
---@field skinMix number

---@class FaceAppearance
---@field blend FaceBlend?
---@field shape unknown?
---@field features table<string, number>
---@field overlays table<string, number>

---@class HairAppearance
---@field style ClothingComponentVariation
---@field color integer
---@field highlights integer

---@class BodyAppearance
---@field torso ClothingComponentVariation
---@field legs ClothingComponentVariation
---@field bags ClothingComponentVariation
---@field shoes ClothingComponentVariation
---@field accessories ClothingComponentVariation
---@field undershirt ClothingComponentVariation
---@field bodyArmor ClothingComponentVariation
---@field decals ClothingComponentVariation
---@field tops ClothingComponentVariation

---@class PropAppearance
---@field hats ClothingPropVariation
---@field glasses ClothingPropVariation
---@field ears ClothingPropVariation
---@field watches ClothingPropVariation
---@field bracelets ClothingPropVariation

---@class GameOutfitGlobal
---@field drawable integer global drawable id, as clothing sites list them
---@field texture integer?

---@class GameOutfit
---@field components table<integer, ClothingComponentInput | GameOutfitGlobal>? component id -> variation
---@field props table<integer, ClothingPropInput | GameOutfitGlobal>? prop id -> variation

---@class PlayerAppearance
---@field face FaceAppearance
---@field hair HairAppearance
---@field body BodyAppearance
---@field props PropAppearance

Clothing.Components = {
    FACE = 0,
    BEARD = 1,
    HAIR = 2,
    TORSO = 3,
    LEGS = 4,
    BAGS = 5,
    SHOES = 6,
    ACCESSORIES = 7,
    UNDERSHIRT = 8,
    BODY_ARMOR = 9,
    DECALS = 10,
    TOPS = 11,
}

Clothing.Props = {
    HATS = 0,
    GLASSES = 1,
    EARS = 2,
    WATCHES = 6,
    BRACELETS = 7,
}

Clothing.Variations = {
    DRAWABLE = 0,
    TEXTURE = 1,
    PALETTE = 2,
}

Clothing.BodyComponents = {
    torso = Clothing.Components.TORSO,
    legs = Clothing.Components.LEGS,
    bags = Clothing.Components.BAGS,
    shoes = Clothing.Components.SHOES,
    accessories = Clothing.Components.ACCESSORIES,
    undershirt = Clothing.Components.UNDERSHIRT,
    bodyArmor = Clothing.Components.BODY_ARMOR,
    decals = Clothing.Components.DECALS,
    tops = Clothing.Components.TOPS,
}

Clothing.PropSlots = {
    hats = Clothing.Props.HATS,
    glasses = Clothing.Props.GLASSES,
    ears = Clothing.Props.EARS,
    watches = Clothing.Props.WATCHES,
    bracelets = Clothing.Props.BRACELETS,
}

Clothing.FACE_COUNT = 46

---@return FaceBlend
local function defaultFaceBlend()
    return { shapeFirst = 0, shapeSecond = 0, skinFirst = 0, skinSecond = 0, shapeMix = 0.0, skinMix = 0.0 }
end

-- The game can not read head blend data back, so the last applied one is kept here.
---@type FaceBlend
local currentFaceBlend = defaultFaceBlend()

---@param model number
---@return boolean
local function isFreemodeModel(model)
    return model == `mp_m_freemode_01` or model == `mp_f_freemode_01`
end

---@param value unknown
---@param fallback integer
---@return integer
local function normalizeInteger(value, fallback)
    local numeric = tonumber(value)
    if not numeric then
        return fallback
    end

    return math.floor(numeric)
end

---@param value unknown
---@return string
local function normalizeCollectionName(value)
    if type(value) == 'string' then
        return value
    end

    return ''
end

---@param ped integer|nil
---@return integer
local function resolvePed(ped)
    if ped then
        return ped
    end

    return lib.cache.ped
end

---@return ClothingPropVariation
local function emptyPropVariation()
    return {
        collection = '',
        drawable = -1,
        texture = 0,
    }
end

---@param lhs ClothingVariation|nil
---@param rhs ClothingVariation|nil
---@return boolean
local function sameVariation(lhs, rhs)
    if type(lhs) ~= 'table' or type(rhs) ~= 'table' then
        return false
    end

    return normalizeCollectionName(lhs.collection) == normalizeCollectionName(rhs.collection)
      and normalizeInteger(lhs.drawable, -1) == normalizeInteger(rhs.drawable, -1)
end

---@param componentId integer
---@param globalDrawable integer
---@param texture integer|nil
---@param palette integer|nil
---@param ped integer|nil
---@return ClothingComponentVariation
function Clothing.GetComponentFromGlobal(componentId, globalDrawable, texture, palette, ped)
    local targetPed = resolvePed(ped)

    return {
        collection = GetPedCollectionNameFromDrawable(targetPed, componentId, globalDrawable),
        drawable = math.floor(GetPedCollectionLocalIndexFromDrawable(targetPed, componentId, globalDrawable)),
        texture = normalizeInteger(texture, 0),
        palette = normalizeInteger(palette, 0),
    }
end

---@param propId integer
---@param globalDrawable integer
---@param texture integer|nil
---@param ped integer|nil
---@return ClothingPropVariation
function Clothing.GetPropFromGlobal(propId, globalDrawable, texture, ped)
    if normalizeInteger(globalDrawable, -1) < 0 then
        return emptyPropVariation()
    end

    local targetPed = resolvePed(ped)

    return {
        collection = GetPedCollectionNameFromProp(targetPed, propId, globalDrawable),
        drawable = math.floor(GetPedCollectionLocalIndexFromProp(targetPed, propId, globalDrawable)),
        texture = normalizeInteger(texture, 0),
    }
end

---@param componentId integer
---@param ped integer|nil
---@return ClothingComponentVariation
function Clothing.GetCurrentComponent(componentId, ped)
    local targetPed = resolvePed(ped)

    return {
        collection = GetPedDrawableVariationCollectionName(targetPed, componentId),
        drawable = math.floor(GetPedDrawableVariationCollectionLocalIndex(targetPed, componentId)),
        texture = math.floor(GetPedTextureVariation(targetPed, componentId)),
        palette = math.floor(GetPedPaletteVariation(targetPed, componentId)),
    }
end

---@param propId integer
---@param ped integer|nil
---@return ClothingPropVariation
function Clothing.GetCurrentProp(propId, ped)
    local targetPed = resolvePed(ped)
    local drawable = GetPedPropIndex(targetPed, propId)

    if drawable < 0 then
        return emptyPropVariation()
    end

    return {
        collection = GetPedPropCollectionName(targetPed, propId),
        drawable = math.floor(GetPedPropCollectionLocalIndex(targetPed, propId)),
        texture = math.floor(GetPedPropTextureIndex(targetPed, propId)),
    }
end

---@param componentId integer
---@param raw unknown
---@param ped integer|nil
---@param fallback ClothingComponentVariation|nil
---@return ClothingComponentVariation
function Clothing.NormalizeComponent(componentId, raw, ped, fallback)
    local base = fallback or Clothing.GetCurrentComponent(componentId, ped)

    if type(raw) == 'table' then
        return {
            collection = normalizeCollectionName(raw.collection or base.collection),
            drawable = normalizeInteger(raw.drawable, base.drawable),
            texture = normalizeInteger(raw.texture, base.texture),
            palette = normalizeInteger(raw.palette, base.palette),
        }
    end

    local globalDrawable = tonumber(raw)
    if globalDrawable then
        return Clothing.GetComponentFromGlobal(
            componentId,
            math.floor(globalDrawable),
            base.texture,
            base.palette,
            ped
        )
    end

    return {
        collection = normalizeCollectionName(base.collection),
        drawable = normalizeInteger(base.drawable, 0),
        texture = normalizeInteger(base.texture, 0),
        palette = normalizeInteger(base.palette, 0),
    }
end

---@param propId integer
---@param raw unknown
---@param ped integer|nil
---@param fallback ClothingPropVariation|nil
---@return ClothingPropVariation
function Clothing.NormalizeProp(propId, raw, ped, fallback)
    local base = fallback or Clothing.GetCurrentProp(propId, ped)

    if type(raw) == 'table' then
        local drawable = normalizeInteger(raw.drawable, base.drawable)
        if drawable < 0 then
            return emptyPropVariation()
        end

        return {
            collection = normalizeCollectionName(raw.collection or base.collection),
            drawable = drawable,
            texture = normalizeInteger(raw.texture, base.texture),
        }
    end

    local globalDrawable = tonumber(raw)
    if globalDrawable then
        return Clothing.GetPropFromGlobal(propId, math.floor(globalDrawable), base.texture, ped)
    end

    return {
        collection = normalizeCollectionName(base.collection),
        drawable = normalizeInteger(base.drawable, -1),
        texture = normalizeInteger(base.texture, 0),
    }
end

---@param raw unknown
---@return FaceBlend
function Clothing.SanitizeFaceBlend(raw)
    local blend = defaultFaceBlend()
    if type(raw) ~= 'table' then
        return blend
    end

    for _, key in ipairs({ 'shapeFirst', 'shapeSecond', 'skinFirst', 'skinSecond' }) do
        blend[key] = math.max(0, math.min(Clothing.FACE_COUNT - 1, normalizeInteger(raw[key], 0)))
    end
    for _, key in ipairs({ 'shapeMix', 'skinMix' }) do
        blend[key] = math.max(0.0, math.min(1.0, tonumber(raw[key]) or 0.0))
    end
    return blend
end

---@return FaceBlend
function Clothing.GetFaceBlend()
    return Clothing.SanitizeFaceBlend(currentFaceBlend)
end

---@param ped integer|nil
---@param blend FaceBlend
function Clothing.SetFaceBlend(ped, blend)
    local targetPed = resolvePed(ped)
    currentFaceBlend = Clothing.SanitizeFaceBlend(blend)

    local b = currentFaceBlend
    SetPedHeadBlendData(targetPed, b.shapeFirst, b.shapeSecond, 0, b.skinFirst, b.skinSecond, 0, b.shapeMix, b.skinMix, 0.0, false)
end

---@param ped integer|nil
---@return PlayerAppearance
function Clothing.CaptureAppearance(ped)
    local targetPed = resolvePed(ped)
    ---@type PlayerAppearance
    local appearance = {
        face = {
            blend = Clothing.SanitizeFaceBlend(currentFaceBlend),
            features = {},
            overlays = {},
        },
        hair = {
            style = Clothing.GetCurrentComponent(Clothing.Components.HAIR, targetPed),
            color = GetPedHairColor(targetPed),
            highlights = GetPedHairHighlightColor(targetPed),
        },
        ---@diagnostic disable-next-line: missing-fields
        body = {} --[[@as BodyAppearance]],
        ---@diagnostic disable-next-line: missing-fields
        props = {} --[[@as PropAppearance]],
    }

    for name, componentId in pairs(Clothing.BodyComponents) do
        appearance.body[name] = Clothing.GetCurrentComponent(componentId, targetPed)
    end

    for name, propId in pairs(Clothing.PropSlots) do
        appearance.props[name] = Clothing.GetCurrentProp(propId, targetPed)
    end

    return appearance
end

---@param raw unknown
---@param ped integer|nil
---@return PlayerAppearance
function Clothing.NormalizeAppearance(raw, ped)
    local appearance = Clothing.CaptureAppearance(ped)
    if type(raw) ~= 'table' then
        return appearance
    end

    local targetPed = resolvePed(ped)
    local source = raw

    if type(source.face) == 'table' and type(source.face.blend) == 'table' then
        appearance.face.blend = Clothing.SanitizeFaceBlend(source.face.blend)
    end

    if type(source.hair) == 'table' then
        appearance.hair.style = Clothing.NormalizeComponent(
            Clothing.Components.HAIR,
            source.hair.style,
            targetPed,
            appearance.hair.style
        )
        appearance.hair.color = normalizeInteger(source.hair.color, appearance.hair.color)
        appearance.hair.highlights = normalizeInteger(source.hair.highlights, appearance.hair.highlights)
    end

    if type(source.body) == 'table' then
        for name, componentId in pairs(Clothing.BodyComponents) do
            appearance.body[name] = Clothing.NormalizeComponent(
                componentId,
                source.body[name],
                targetPed,
                appearance.body[name]
            )
        end
    end

    if type(source.props) == 'table' then
        for name, propId in pairs(Clothing.PropSlots) do
            appearance.props[name] = Clothing.NormalizeProp(
                propId,
                source.props[name],
                targetPed,
                appearance.props[name]
            )
        end
    end

    return appearance
end

---@param ped integer
---@param componentId integer
---@param variation ClothingComponentInput
function Clothing.ApplyComponent(ped, componentId, variation)
    local normalized = Clothing.NormalizeComponent(componentId, variation, ped)

    SetPedCollectionComponentVariation(
        ped,
        componentId,
        normalized.collection,
        normalized.drawable,
        normalized.texture,
        normalized.palette
    )
end

---@param ped integer
---@param propId integer
---@param variation ClothingPropInput
function Clothing.ApplyProp(ped, propId, variation)
    local normalized = Clothing.NormalizeProp(propId, variation, ped)

    if normalized.drawable < 0 then
        ClearPedProp(ped, propId)
        return
    end

    SetPedCollectionPropIndex(
        ped,
        propId,
        normalized.collection,
        normalized.drawable,
        normalized.texture,
        true
    )
end

---@param raw unknown
---@return ClothingComponentVariation
function Clothing.SanitizeComponent(raw)
    if type(raw) ~= 'table' then
        return { collection = '', drawable = 0, texture = 0, palette = 0 }
    end

    return {
        collection = normalizeCollectionName(raw.collection),
        drawable = math.max(0, normalizeInteger(raw.drawable, 0)),
        texture = math.max(0, normalizeInteger(raw.texture, 0)),
        palette = math.max(0, normalizeInteger(raw.palette, 0)),
    }
end

---@param raw unknown
---@return ClothingPropVariation
function Clothing.SanitizeProp(raw)
    if type(raw) ~= 'table' then
        return emptyPropVariation()
    end

    local drawable = normalizeInteger(raw.drawable, -1)
    if drawable < 0 then
        return emptyPropVariation()
    end

    return {
        collection = normalizeCollectionName(raw.collection),
        drawable = drawable,
        texture = math.max(0, normalizeInteger(raw.texture, 0)),
    }
end

---@param raw unknown
---@return PlayerAppearance?
function Clothing.SanitizeAppearance(raw)
    if type(raw) ~= 'table' then
        return nil
    end

    local hair = type(raw.hair) == 'table' and raw.hair or nil

    ---@type PlayerAppearance
    local appearance = {
        hair = {
            style = Clothing.SanitizeComponent(hair?.style),
            color = math.max(0, normalizeInteger(hair?.color, 0)),
            highlights = math.max(0, normalizeInteger(hair?.highlights, 0)),
        },
        ---@diagnostic disable-next-line: missing-fields
        body = {},
        ---@diagnostic disable-next-line: missing-fields
        props = {},
        face = {
            blend = Clothing.SanitizeFaceBlend(type(raw.face) == 'table' and raw.face.blend),
            features = {},
            overlays = {},
        },
    }

    local body = type(raw.body) == 'table' and raw.body or nil
    for name in pairs(Clothing.BodyComponents) do
        appearance.body[name] = Clothing.SanitizeComponent(body and body[name])
    end

    local props = type(raw.props) == 'table' and raw.props or nil
    for name in pairs(Clothing.PropSlots) do
        appearance.props[name] = Clothing.SanitizeProp(props and props[name])
    end

    return appearance
end

---@param appearance PlayerAppearance
---@param ped integer|nil
function Clothing.ApplyAppearance(appearance, ped)
    local targetPed = resolvePed(ped)
    local normalized = Clothing.NormalizeAppearance(appearance, targetPed)

    if isFreemodeModel(GetEntityModel(targetPed)) then
        Clothing.SetFaceBlend(targetPed, normalized.face.blend or defaultFaceBlend())
    end
    Clothing.ApplyComponent(targetPed, Clothing.Components.HAIR, normalized.hair.style)
    SetPedHairColor(targetPed, normalized.hair.color, normalized.hair.highlights)

    for name, componentId in pairs(Clothing.BodyComponents) do
        Clothing.ApplyComponent(targetPed, componentId, normalized.body[name])
    end

    for name, propId in pairs(Clothing.PropSlots) do
        Clothing.ApplyProp(targetPed, propId, normalized.props[name])
    end
end

---@param componentId integer
---@param ped integer|nil
---@return number
function Clothing.GetDrawableCount(componentId, ped)
    local targetPed = resolvePed(ped)
    return GetNumberOfPedDrawableVariations(targetPed, componentId)
end

---@param componentId integer
---@param drawableId integer
---@param ped integer|nil
---@return number
function Clothing.GetTextureCount(componentId, drawableId, ped)
    local targetPed = resolvePed(ped)
    return GetNumberOfPedTextureVariations(targetPed, componentId, drawableId)
end

---@param propId integer
---@param ped integer|nil
---@return number
function Clothing.GetPropDrawableCount(propId, ped)
    local targetPed = resolvePed(ped)
    return GetNumberOfPedPropDrawableVariations(targetPed, propId)
end

---@param propId integer
---@param drawableId integer
---@param ped integer|nil
---@return number
function Clothing.GetPropTextureCount(propId, drawableId, ped)
    local targetPed = resolvePed(ped)
    return GetNumberOfPedPropTextureVariations(targetPed, propId, drawableId)
end

---@param componentId integer
---@param ped integer|nil
---@return ClothingComponentOption[]
function Clothing.BuildComponentOptions(componentId, ped)
    ---@type ClothingComponentOption[]
    local options = {}
    local targetPed = resolvePed(ped)
    local total = Clothing.GetDrawableCount(componentId, targetPed)

    for globalDrawable = 0, total - 1 do
        options[globalDrawable + 1] = {
            label = globalDrawable,
            value = Clothing.GetComponentFromGlobal(componentId, globalDrawable, 0, 0, targetPed),
        }
    end

    return options
end

---@param propId integer
---@param noLabel string
---@param ped integer|nil
---@return ClothingPropOption[]
function Clothing.BuildPropOptions(propId, noLabel, ped)
    ---@type ClothingPropOption[]
    local options = {
        {
            label = noLabel,
            value = emptyPropVariation(),
        },
    }
    local targetPed = resolvePed(ped)
    local total = Clothing.GetPropDrawableCount(propId, targetPed)

    for globalDrawable = 0, total - 1 do
        options[globalDrawable + 2] = {
            label = globalDrawable,
            value = Clothing.GetPropFromGlobal(propId, globalDrawable, 0, targetPed),
        }
    end

    return options
end

---@param options (ClothingComponentOption|ClothingPropOption)[]
---@param current ClothingVariation
---@return integer
function Clothing.FindOptionIndex(options, current)
    for index = 1, #options do
        if sameVariation(options[index].value, current) then
            return index - 1
        end
    end

    return 0
end
