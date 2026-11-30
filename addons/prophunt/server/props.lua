local prophunt = require('addons.prophunt.shared.components')

local games = core.game
local ecsCore = lib.ecs.core

local props = {}

---@param ctx EcsContext
---@param entity EcsEntity
---@return boolean
function props.isHidden(ctx, entity)
    local player = ctx.read(entity, ecsCore.Player, 'serverId')
    return player ~= nil and games.getTeam(player) == 'props' and not ctx.has(entity, prophunt.Found)
end

return props
