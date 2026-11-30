local FIRST_PERSON_VIEW_MODE <const> = 4

local ecs = lib.ecs

---@type EcsPublicWorld?
local world
---@type EcsCoreHandle?
local handle

local function disposeWorld()
    if world == nil then return end
    local current = world
    world, handle = nil, nil
    current:dispose()
end

local stepWorld = lib.activeLoop(function() return world end, function()
    (world --[[@as EcsPublicWorld]]):step(GetGameTimer())
end)

---@param mode string?
local function syncWorld(mode)
    if world and world.mode == mode then return end

    disposeWorld()
    if mode and ecs.getMode(mode) then
        world, handle = ecs.createWorld(mode, { mirror = true })
        stepWorld()
    end
end

---@return EcsPublicWorld?
function ecs.worldOf()
    return world
end

lib.onClient(lib.CLIENT_EVENT.ECS_SYNC, function(payload)
    if world == nil or handle == nil or world.mode ~= payload.mode then return end
    handle.applySync(payload.batch, payload.snapshot)
end)

lib.onClient(lib.CLIENT_EVENT.GAME_STATE, function(payload)
    syncWorld(payload.mode)

    if payload.mode == nil then
        lib.cache.set('game', nil)
        lib.cache.set('gameTeam', nil)
        return
    end

    lib.cache.set('game', payload)
    lib.cache.set('gameTeam', payload.team)
end)

lib.onCache('game', lib.activeLoop(function() return lib.cache.game?.firstPerson end, function()
    SetFollowPedCamViewMode(FIRST_PERSON_VIEW_MODE)
end))
