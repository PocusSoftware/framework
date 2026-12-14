local ecs = lib.ecs

local Phase = ecs.phases('sumo.Phase', { 'waiting', 'fighting', 'suddenDeath', 'intermission', 'finished' }, {
    waiting = { 'fighting', 'finished' },
    fighting = { 'suddenDeath', 'intermission', 'finished' },
    suddenDeath = { 'intermission', 'finished' },
    intermission = { 'fighting', 'finished' },
})

return {
    Phase = Phase,

    Fighter = ecs.component('sumo.Fighter', { color = 'integer', wins = { 'integer', 0 }, vehicle = { 'integer', 1 } }, { replicate = true }),

    Alive = ecs.tag('sumo.Alive', { replicate = true }),
    Ready = ecs.tag('sumo.Ready'),

    Match = ecs.resource('sumo.Match', {
        phase = Phase,
        firstLayout = { 'integer', 1 },
        remix = { 'boolean', false },
        checkpoint = { 'integer', 0 },
        checkpointAt = { 'time', 0 },
        round = { 'integer', 0 },
        rounds = { 'integer', 0 },
        endsAt = { 'time', 0 },
        zoneStartedAt = { 'time', 0 },
    }, { replicate = true }),

    VehiclePicked = ecs.event('sumo.VehiclePicked', { { 'fighter', 'entity' }, { 'step', 'integer' } }),
    RingLeft = ecs.event('sumo.RingLeft', { { 'fighter', 'entity' } }),
    FighterEliminated = ecs.event('sumo.FighterEliminated', { { 'fighter', 'entity' } }),
    RoundBegan = ecs.event('sumo.RoundBegan', { { 'round', 'integer' } }),
    RoundTimeUp = ecs.event('sumo.RoundTimeUp', { { 'round', 'integer' } }),
    RoundDecided = ecs.event('sumo.RoundDecided', { { 'round', 'integer' }, { 'winner', 'entity' } }),
    NextRoundDue = ecs.event('sumo.NextRoundDue', {}),
}
