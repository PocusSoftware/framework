local ecs = lib.ecs
local config = require('addons.carfootball.config.shared')
local session = require('addons.carfootball.client.session')

return {
    MyDriver = ecs.tag('carfootball.MyDriver', { onAdd = session.lockSeatbelt, onRemove = session.reset }),

    LocalDriver = ecs.resource('carfootball.LocalDriver', {
        boost = { 'number', config.CarFootball.boost.max },
        boostCooldownUntil = { 'integer', 0 },
        beamsUntil = { 'integer', 0 },
        sawOvertime = { 'boolean', false },
    }),

    GoalAnnounced = ecs.event('carfootball.GoalAnnounced', { { 'team', 'string' }, { 'coords', 'vector3' } }),
    DriverSpawned = ecs.event('carfootball.DriverSpawned', {}),
}
