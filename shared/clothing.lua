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
    for i = 0, GetNumberOfPedDrawableVariations(PlayerPedId(), componentId), 1 do
        if IsPedComponentVariationValid(PlayerPedId(), componentId, i) then
            count = count + 1
        end
    end
    return count
end

function Clothing.GetTextureCount(componentId, drawableId)
    local count = 0
    for i = 0, GetNumberOfPedDrawableVariations(PlayerPedId(), componentId), 1 do
        if IsPedComponentVariationValid(PlayerPedId(), componentId, drawableId, i) then
            count = count + 1
        end
    end
    return count
end

function Clothing.GetPropDrawableCount(propId)
    return GetNumberOfPedPropDrawableVariations(PlayerPedId(), propId)
end

function Clothing.GetPropTextureCount(propId, drawableId)
    return GetNumberOfPedPropTextureVariations(PlayerPedId(), propId, drawableId)
end

function Clothing.GetCurrentComponent(componentId)
    return {
        drawable = GetPedDrawableVariation(PlayerPedId(), componentId),
        texture = GetPedTextureVariation(PlayerPedId(), componentId),
        palette = GetPedPaletteVariation(PlayerPedId(), componentId),
    }
end

function Clothing.GetCurrentProp(propId)
    return {
        drawable = GetPedPropIndex(PlayerPedId(), propId),
        texture = GetPedPropTextureIndex(PlayerPedId(), propId),
    }
end
