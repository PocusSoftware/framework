local ecs = lib.ecs

local DoesEntityExist = DoesEntityExist
local DeleteEntity = DeleteEntity

local Phase = ecs.phases('carfootball.Phase', { 'waiting', 'playing', 'overtime', 'finished' }, {
    waiting = { 'playing', 'finished' },
    playing = { 'overtime', 'finished' },
    overtime = { 'finished' },
})

---@param phase integer
---@return boolean
local function inPlay(phase)
    return phase == Phase.playing or phase == Phase.overtime
end

---@class CarFootballBallStore : EcsStore
---@field netId integer[]

---@class CarFootballBallPendingStore : EcsStore
---@field handle integer[]
---@field kickoffId integer[]
---@field createdAt integer[]
---@field failed boolean[]
---@field adopted boolean[]

---@param store CarFootballBallPendingStore
---@param slot integer
local function deleteUnadoptedBall(store, slot)
    if store.adopted[slot] then return end

    local handle = store.handle[slot]
    if DoesEntityExist(handle) then
        DeleteEntity(handle)
    end
end

return {
    Phase = Phase,
    inPlay = inPlay,

    Ball = ecs.component('carfootball.Ball', { netId = 'integer' }, { replicate = true }),
    BallPending = ecs.component('carfootball.BallPending', {
        handle = 'integer',
        kickoffId = 'integer',
        createdAt = 'integer',
        failed = { 'boolean', false },
        adopted = { 'boolean', false },
    }, { onRemove = deleteUnadoptedBall }),

    OnField = ecs.tag('carfootball.OnField'),

    Match = ecs.resource('carfootball.Match', {
        phase = Phase,
        hasTimeLimit = { 'boolean', false },
        endsAt = { 'time', 0 },
        pausedTimeLeft = { 'integer', 0 },
        ballInPlay = { 'boolean', false },
        kickoffId = { 'integer', 0 },
        ballAttempts = { 'integer', 0 },
    }, { replicate = { 'phase', 'hasTimeLimit', 'endsAt', 'pausedTimeLeft' } }),
    Score = ecs.resource('carfootball.Score', {
        teamA = { 'integer', 0 },
        teamB = { 'integer', 0 },
    }, { replicate = true }),
    VehicleChoice = ecs.resource('carfootball.VehicleChoice', {
        vehicleIndex = { 'integer', 1 },
        pickedAt = { 'integer', 0 },
    }, { replicate = { 'vehicleIndex' } }),

    GoalScored = ecs.event('carfootball.GoalScored', { { 'team', 'string' }, { 'coords', 'vector3' } }),
    BallFell = ecs.event('carfootball.BallFell', {}),
    BallVanished = ecs.event('carfootball.BallVanished', {}),
    DriverFell = ecs.event('carfootball.DriverFell', { { 'driver', 'entity' } }),
    TimeRanOut = ecs.event('carfootball.TimeRanOut', {}),
    KickoffDue = ecs.event('carfootball.KickoffDue', {}),
    KickoffDelayPassed = ecs.event('carfootball.KickoffDelayPassed', { { 'kickoffId', 'integer' } }),
    GoalDelayPassed = ecs.event('carfootball.GoalDelayPassed', { { 'kickoffId', 'integer' }, { 'team', 'string' } }),
    RespawnDue = ecs.event('carfootball.RespawnDue', { { 'driver', 'entity' }, { 'kickoffId', 'integer' } }),
    VehiclePickRequested = ecs.event('carfootball.VehiclePickRequested', { { 'driver', 'entity' }, { 'index', 'integer' } }),
    MatchDecided = ecs.event('carfootball.MatchDecided', { { 'winnerTeam', 'string' } }),
}
