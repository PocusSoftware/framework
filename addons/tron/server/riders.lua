local tron = require('addons.tron.shared.components')

local core = lib.ecs.core

local riders = {
    RACING = { with = { tron.Rider, tron.OnBike, core.Player, core.HasPed }, without = { tron.Dying, tron.OutOfLives } },
}

---@param ctx EcsContext
---@param rider EcsEntity
function riders.clearTrail(ctx, rider)
    local children = ctx.children(rider)
    for i = 1, #children do
        if ctx.has(children[i], tron.TrailSegment) then
            ctx.destroy(children[i])
        end
    end

    local store = ctx.view(tron.TrailBuilder) --[[@as TronTrailBuilderStore]]
    local slot = store.slot[rider]
    if slot then
        store.pointIndex[slot] = 0
        store.hasLastPoint[slot] = false
    end
end

---@param ctx EcsContext
---@param rider EcsEntity
---@param def EcsDef
---@param on boolean
function riders.setTag(ctx, rider, def, on)
    local has = ctx.has(rider, def)
    if on and not has then
        ctx.add(rider, def)
    elseif not on and has then
        ctx.remove(rider, def)
    end
end

---@param ctx EcsContext
---@return integer[]
function riders.alivePlayers(ctx)
    local store = ctx.view(tron.Rider) --[[@as TronRiderStore]]
    local players = ctx.view(core.Player)
    local list = {}
    for i = 1, store.count do
        local entity = store.entity[i]
        local playerSlot = players.slot[entity]
        if playerSlot and store.lives[i] > 0 then
            list[#list + 1] = players.serverId[playerSlot]
        end
    end
    return list
end

return riders
