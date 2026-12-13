local ecs = lib.ecs
local zone = require('addons.tron.config.shared').Tron.suddenDeath

---@param now integer
---@param startedAt integer
---@return number
local function zoneRadius(now, startedAt)
    if startedAt == 0 then return math.huge end
    local progress = math.max(0.0, math.min((now - startedAt) / (zone.shrinkTime * 1000), 1.0))
    return zone.startRadius + (zone.endRadius - zone.startRadius) * progress
end

local Phase = ecs.phases('tron.Phase', { 'waiting', 'racing', 'suddenDeath', 'finished' }, {
    waiting = { 'racing', 'finished' },
    racing = { 'suddenDeath', 'finished' },
    suddenDeath = { 'finished' },
})

---@param phase integer
---@return boolean
local function inPlay(phase)
    return phase == Phase.racing or phase == Phase.suddenDeath
end

return {
    Phase = Phase,
    inPlay = inPlay,
    zoneRadius = zoneRadius,

    Rider = ecs.component('tron.Rider', { color = 'integer', lives = 'integer' }, { replicate = true }),
    TrailBuilder = ecs.component('tron.TrailBuilder', {
        pointIndex = { 'integer', 0 },
        lastBikeX = { 'number', 0.0 },
        lastBikeY = { 'number', 0.0 },
        lastBikeZ = { 'number', 0.0 },
        lastPointX = { 'number', 0.0 },
        lastPointY = { 'number', 0.0 },
        lastPointZ = { 'number', 0.0 },
        hasLastPoint = { 'boolean', false },
    }),
    Protected = ecs.component('tron.Protected', { endsAt = 'time' }, { replicate = true }),
    TrailSegment = ecs.component('tron.TrailSegment', {
        ownerPlayer = 'integer',
        pointIndex = 'integer',
        ax = 'number',
        ay = 'number',
        az = 'number',
        bx = 'number',
        by = 'number',
        bz = 'number',
        cx = 'number',
        cy = 'number',
        cz = 'number',
        radius = 'number',
    }),
    Pickup = ecs.component('tron.Pickup', { kind = 'string', x = 'number', y = 'number', z = 'number' }, { replicate = true }),
    Vanishing = ecs.component('tron.Vanishing', {
        vanishStartedAt = 'integer',
        startOpacity = 'number',
        r = 'integer',
        g = 'integer',
        b = 'integer',
    }),

    OnBike = ecs.tag('tron.OnBike', { replicate = true }),
    Dying = ecs.tag('tron.Dying'),
    AwaitingRespawn = ecs.tag('tron.AwaitingRespawn'),
    OutOfLives = ecs.tag('tron.OutOfLives'),

    MatchClock = ecs.resource('tron.MatchClock', {
        phase = Phase,
        endsAt = { 'time', 0 },
        suddenDeathStartedAt = { 'time', 0 },
        startedAt = { 'integer', 0 },
        nextPickupAt = { 'integer', 0 },
    }, { replicate = { 'phase', 'endsAt', 'suddenDeathStartedAt' } }),

    TrailHit = ecs.event('tron.TrailHit', { { 'rider', 'entity' }, { 'trailOwner', 'integer' } }),
    ZoneLeft = ecs.event('tron.ZoneLeft', { { 'rider', 'entity' } }),
    PickupCollected = ecs.event('tron.PickupCollected', { { 'rider', 'entity' }, { 'kind', 'string' } }),
    DeathTimedOut = ecs.event('tron.DeathTimedOut', { { 'rider', 'entity' } }),
    RespawnDue = ecs.event('tron.RespawnDue', { { 'rider', 'entity' } }),
    MatchTimeUp = ecs.event('tron.MatchTimeUp', { { 'at', 'integer' } }),
    MatchDecided = ecs.event('tron.MatchDecided', { { 'winner', 'integer' } }),
}
