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

---@class FaceAppearance
---@field shape unknown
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

---@class PlayerAppearance
---@field face FaceAppearance
---@field hair HairAppearance
---@field body BodyAppearance
---@field props PropAppearance

---@class LegacyHairAppearance
---@field style integer
---@field color integer
---@field highlights integer

---@class LegacyBodyAppearance
---@field torso integer
---@field legs integer
---@field bags integer
---@field shoes integer
---@field accessories integer
---@field undershirt integer
---@field bodyArmor integer
---@field decals integer
---@field tops integer

---@class LegacyPropAppearance
---@field hats integer
---@field glasses integer
---@field ears integer
---@field watches integer
---@field bracelets integer

---@class LegacyPlayerAppearance
---@field face FaceAppearance
---@field hair LegacyHairAppearance
---@field body LegacyBodyAppearance
---@field props LegacyPropAppearance

---@class ClothingComponentOption
---@field label integer
---@field value ClothingComponentVariation

---@class ClothingPropOption
---@field label integer|string
---@field value ClothingPropVariation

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

    return elib.cache.ped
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

---@param ped integer|nil
---@param componentId integer
---@param globalDrawable integer
---@param texture integer|nil
---@param palette integer|nil
---@return ClothingComponentVariation
function Clothing.GetComponentFromGlobal(componentId, globalDrawable, texture, palette, ped)
    local targetPed = resolvePed(ped)

    return {
        collection = GetPedCollectionNameFromDrawable(targetPed, componentId, globalDrawable),
        drawable = GetPedCollectionLocalIndexFromDrawable(targetPed, componentId, globalDrawable),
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
        drawable = GetPedCollectionLocalIndexFromProp(targetPed, propId, globalDrawable),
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
        drawable = GetPedDrawableVariationCollectionLocalIndex(targetPed, componentId),
        texture = GetPedTextureVariation(targetPed, componentId),
        palette = GetPedPaletteVariation(targetPed, componentId),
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
        drawable = GetPedPropCollectionLocalIndex(targetPed, propId),
        texture = GetPedPropTextureIndex(targetPed, propId),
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

---@param ped integer|nil
---@return PlayerAppearance
function Clothing.CaptureAppearance(ped)
    local targetPed = resolvePed(ped)
    ---@type PlayerAppearance
    local appearance = {
        face = {
            shape = GetPedHeadBlendData(targetPed),
            features = {},
            overlays = {},
        },
        hair = {
            style = Clothing.GetCurrentComponent(Clothing.Components.HAIR, targetPed),
            color = GetPedHairColor(targetPed),
            highlights = GetPedHairHighlightColor(targetPed),
        },
        body = {
            torso = Clothing.GetCurrentComponent(Clothing.BodyComponents.torso, targetPed),
            legs = Clothing.GetCurrentComponent(Clothing.BodyComponents.legs, targetPed),
            bags = Clothing.GetCurrentComponent(Clothing.BodyComponents.bags, targetPed),
            shoes = Clothing.GetCurrentComponent(Clothing.BodyComponents.shoes, targetPed),
            accessories = Clothing.GetCurrentComponent(Clothing.BodyComponents.accessories, targetPed),
            undershirt = Clothing.GetCurrentComponent(Clothing.BodyComponents.undershirt, targetPed),
            bodyArmor = Clothing.GetCurrentComponent(Clothing.BodyComponents.bodyArmor, targetPed),
            decals = Clothing.GetCurrentComponent(Clothing.BodyComponents.decals, targetPed),
            tops = Clothing.GetCurrentComponent(Clothing.BodyComponents.tops, targetPed),
        },
        props = {
            hats = Clothing.GetCurrentProp(Clothing.PropSlots.hats, targetPed),
            glasses = Clothing.GetCurrentProp(Clothing.PropSlots.glasses, targetPed),
            ears = Clothing.GetCurrentProp(Clothing.PropSlots.ears, targetPed),
            watches = Clothing.GetCurrentProp(Clothing.PropSlots.watches, targetPed),
            bracelets = Clothing.GetCurrentProp(Clothing.PropSlots.bracelets, targetPed),
        },
    }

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

---@param appearance PlayerAppearance|LegacyPlayerAppearance
---@param ped integer|nil
function Clothing.ApplyAppearance(appearance, ped)
    local targetPed = resolvePed(ped)
    local normalized = Clothing.NormalizeAppearance(appearance, targetPed)

    if normalized.hair then
        SetPedHeadBlendData(targetPed, 0, 0, 0, 0, 0, 0, 0, 0, 0, false)
        Clothing.ApplyComponent(targetPed, Clothing.Components.HAIR, normalized.hair.style)
        SetPedHairColor(targetPed, normalized.hair.color, normalized.hair.highlights)
    end

    if normalized.body then
        for name, componentId in pairs(Clothing.BodyComponents) do
            Clothing.ApplyComponent(targetPed, componentId, normalized.body[name])
        end
    end

    if normalized.props then
        for name, propId in pairs(Clothing.PropSlots) do
            Clothing.ApplyProp(targetPed, propId, normalized.props[name])
        end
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
        options[#options + 1] = {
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
        options[#options + 1] = {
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
