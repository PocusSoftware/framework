local Config = require('addons.sumo.config.shared')

local SUMO <const> = Config.Sumo
local ARENA <const> = SUMO.arena
local MAX_ARENA_BLOCKS <const> = 400

---@type integer[]
local arenaBlocks = {}

local function buildArena()
    local model = joaat(ARENA.model) & 0xFFFFFFFF
    if not IsModelInCdimage(model) then
        print(('sumo arena model %s does not exist'):format(ARENA.model))
        return
    end

    RequestModel(model)
    while not HasModelLoaded(model) do
        Wait(0)
    end

    local min, max = GetModelDimensions(model)
    local size = max - min
    local center = SUMO.center
    local top = center.z - ARENA.floorDepth
    local steps = math.ceil(ARENA.radius / math.min(size.x, size.y))

    for x = -steps, steps do
        for y = -steps, steps do
            local offset = vec2(x * size.x, y * size.y)
            if #offset <= ARENA.radius and #arenaBlocks < MAX_ARENA_BLOCKS then
                local position = center.xy + offset - vec2(min.x + max.x, min.y + max.y) / 2
                local block = CreateObjectNoOffset(model, position.x, position.y, top - max.z, false, false, false)
                FreezeEntityPosition(block, true)
                SetObjectTextureVariation(block, ARENA.tints[(x + y) % #ARENA.tints + 1])
                arenaBlocks[#arenaBlocks + 1] = block
            end
        end
    end
    SetModelAsNoLongerNeeded(model)
end

CreateThread(buildArena)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= lib.cache.resource then return end

    for i = 1, #arenaBlocks do
        if DoesEntityExist(arenaBlocks[i]) then
            DeleteEntity(arenaBlocks[i])
        end
    end
end)
