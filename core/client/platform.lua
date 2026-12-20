local config = require('core.config.client').Platform
local center = require('core.config.shared').Lobby.coords
local MAX_BLOCKS <const> = 400

---@type integer[]
local blocks = {}
---@type integer?
local loading

local function clear()
    if loading then
        SetModelAsNoLongerNeeded(loading)
        loading = nil
    end
    for i = #blocks, 1, -1 do
        local block = blocks[i]
        if DoesEntityExist(block) then DeleteEntity(block) end
        blocks[i] = nil
    end
end

AddEventHandler('onResourceStop', function(resource)
    if resource == lib.cache.resource then clear() end
end)

---@param model integer
---@return boolean
local function build(model)
    local min, max = GetModelDimensions(model)
    local width, depth = max.x - min.x, max.y - min.y
    if width <= 0 or depth <= 0 or config.size <= 0 then return false end

    local columns = math.ceil(config.size / width)
    local rows = math.ceil(config.size / depth)
    if columns * rows > MAX_BLOCKS then return false end

    local left = center.x - columns * width / 2 - min.x
    local bottom = center.y - rows * depth / 2 - min.y
    local z = center.z - config.floorDepth - max.z
    for x = 0, columns - 1 do
        for y = 0, rows - 1 do
            local block = CreateObjectNoOffset(model, left + x * width, bottom + y * depth, z, false, false, false)
            if block == 0 then return false end
            blocks[#blocks + 1] = block
            FreezeEntityPosition(block, true)
            SetEntityLodDist(block, math.ceil(config.size * 2))
            local edge = x == 0 or y == 0 or x == columns - 1 or y == rows - 1
            SetObjectTextureVariation(block, edge and config.edgeTint or config.tint)
        end
    end
    return true
end

---@param coords vector3 | vector4
---@return boolean
local function ensurePlatform(coords)
    if not config or not config.enabled or #blocks > 0 then return true end
    local distance = math.max(math.abs(coords.x - center.x), math.abs(coords.y - center.y))
    if math.abs(coords.z - center.z) > 5.0 or distance > config.size / 2 then return true end

    ---@type integer
    local model = joaat(config.model) & 0xFFFFFFFF
    if not IsModelInCdimage(model) then
        print(('Platform model %s does not exist'):format(config.model))
        return false
    end

    loading = model
    RequestModel(model)
    RequestCollisionForModel(model)
    local deadline = GetGameTimer() + 10000
    while not HasModelLoaded(model) or not HasCollisionForModelLoaded(model) do
        if GetGameTimer() >= deadline then
            clear()
            print(('Platform model %s timed out'):format(config.model))
            return false
        end
        Wait(0)
    end

    if not build(model) then
        clear()
        print(('Failed to build platform with %s (limit %d blocks)'):format(config.model, MAX_BLOCKS))
        return false
    end
    SetModelAsNoLongerNeeded(model)
    loading = nil
    return true
end

return ensurePlatform
