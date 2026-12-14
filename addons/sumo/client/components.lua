local ecs = lib.ecs

local FLAG_FLY_THROUGH_WINDSCREEN <const> = 32

local function unlockSeatbelt()
    require('addons.sumo.client.arena').clear()
    SetPedConfigFlag(lib.cache.ped, FLAG_FLY_THROUGH_WINDSCREEN, true)
end

return {
    MyFighter = ecs.tag('sumo.MyFighter', { onRemove = unlockSeatbelt }),

    LocalView = ecs.resource('sumo.LocalView', {
        seenRound = { 'integer', 0 },
        wasFighting = { 'boolean', false },
        sawSuddenDeath = { 'boolean', false },
        hudDirty = { 'boolean', true },
    }),

    PedChanged = ecs.event('sumo.PedChanged', {}),
    RoundResultReceived = ecs.event('sumo.RoundResultReceived', { { 'winner', 'integer' } }),
}
