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

---@param componentId integer
---@return number
function Clothing.GetDrawableCount(componentId)
    local count = 0
    for i = 0, GetNumberOfPedDrawableVariations(lib.cache.ped, componentId), 1 do
        if IsPedComponentVariationValid(lib.cache.ped, componentId, i, _) then
            count += 1
        end
    end
    return count
end

---@param componentId integer
---@param drawableId integer
---@return number
function Clothing.GetTextureCount(componentId, drawableId)
    local count = 0
    for i = 0, GetNumberOfPedDrawableVariations(lib.cache.ped, componentId), 1 do
        if IsPedComponentVariationValid(lib.cache.ped, componentId, drawableId, i) then
            count += 1
        end
    end
    return count
end

---@param propId integer
---@return number
function Clothing.GetPropDrawableCount(propId)
    return GetNumberOfPedPropDrawableVariations(lib.cache.ped, propId)
end

---@param propId integer
---@param drawableId integer
---@return number
function Clothing.GetPropTextureCount(propId, drawableId)
    return GetNumberOfPedPropTextureVariations(lib.cache.ped, propId, drawableId)
end

---@param componentId integer
---@return { drawable: number, texture: number, palette: number }
function Clothing.GetCurrentComponent(componentId)
    return {
        drawable = GetPedDrawableVariation(lib.cache.ped, componentId),
        texture = GetPedTextureVariation(lib.cache.ped, componentId),
        palette = GetPedPaletteVariation(lib.cache.ped, componentId),
    }
end

---@param propId integer
---@return { drawable: number, texture: number }
function Clothing.GetCurrentProp(propId)
    return {
        drawable = GetPedPropIndex(lib.cache.ped, propId),
        texture = GetPedPropTextureIndex(lib.cache.ped, propId),
    }
end
