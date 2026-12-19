local rules = require('addons.sumo.shared.rules')
local Config = require('addons.sumo.config.shared')

local SUMO <const> = Config.Sumo
local ARENA <const> = SUMO.arena
local MAX_ARENA_BLOCKS <const> = 400

---@type integer[]
local arenaBlocks = {}

local function buildArena()
    ---@type integer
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

local sumo = require('addons.sumo.shared.components')
---@type integer
local CONTAINER <const> = joaat('prop_container_01a') & 0xFFFFFFFF
---@type integer[]
local barriers = {}
---@type SumoLayout?
local current

local function clear()
    for i = #barriers, 1, -1 do
        if DoesEntityExist(barriers[i]) then DeleteEntity(barriers[i]) end
        barriers[i] = nil
    end
    current = nil
    SetModelAsNoLongerNeeded(CONTAINER)
end

AddEventHandler('onResourceStop', function(resource)
    if resource == lib.cache.resource then clear() end
end)

---@param layout SumoLayout
local function placeBarriers(layout)
    local min, max = GetModelDimensions(CONTAINER)
    local center = SUMO.center
    for _, point in ipairs(layout.barriers) do
        local heading = point[3] + (max.y - min.y > max.x - min.x and 90 or 0)
        local angle = math.rad(heading)
        local ox, oy = (min.x + max.x) / 2, (min.y + max.y) / 2
        local x = center.x + point[1] - ox * math.cos(angle) + oy * math.sin(angle)
        local y = center.y + point[2] - ox * math.sin(angle) - oy * math.cos(angle)
        local object = CreateObjectNoOffset(CONTAINER, x, y, center.z - ARENA.floorDepth - min.z, false, false, false)
        if object == 0 then
            clear()
            return
        end
        SetEntityHeading(object, heading)
        FreezeEntityPosition(object, true)
        barriers[#barriers + 1] = object
    end
    current = layout
    SetModelAsNoLongerNeeded(CONTAINER)
end

---@type EcsSystemSpec
local update = {
    name = 'UpdateArena',
    resources = { read = { sumo.Match } },
    run = function(ctx)
        local match = ctx.resource(sumo.Match)
        if match.phase == sumo.Phase.finished then
            if current then clear() end
            return
        end
        local layout = rules.layout(match)
        if current == layout then return end
        if current then clear() end
        if #layout.barriers == 0 then
            current = layout
        elseif HasModelLoaded(CONTAINER) then
            placeBarriers(layout)
        else
            RequestModel(CONTAINER)
        end
    end,
}

return { update = update, clear = clear }
