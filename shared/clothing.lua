Clothing = {}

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

function Clothing.GetDrawableCount(componentId)
    local count = 0
    for i = 0, GetNumberOfPedDrawableVariations(cache.ped, componentId), 1 do
        if IsPedComponentVariationValid(cache.ped, componentId, i, _) then
            count = count + 1
        end
    end
    return count
end

function Clothing.GetTextureCount(componentId, drawableId)
    local count = 0
    for i = 0, GetNumberOfPedDrawableVariations(cache.ped, componentId), 1 do
        if IsPedComponentVariationValid(cache.ped, componentId, drawableId, i) then
            count = count + 1
        end
    end
    return count
end

function Clothing.GetPropDrawableCount(propId)
    return GetNumberOfPedPropDrawableVariations(cache.ped, propId)
end

function Clothing.GetPropTextureCount(propId, drawableId)
    return GetNumberOfPedPropTextureVariations(cache.ped, propId, drawableId)
end

function Clothing.GetCurrentComponent(componentId)
    return {
        drawable = GetPedDrawableVariation(cache.ped, componentId),
        texture = GetPedTextureVariation(cache.ped, componentId),
        palette = GetPedPaletteVariation(cache.ped, componentId),
    }
end

function Clothing.GetCurrentProp(propId)
    return {
        drawable = GetPedPropIndex(cache.ped, propId),
        texture = GetPedPropTextureIndex(cache.ped, propId),
    }
end
