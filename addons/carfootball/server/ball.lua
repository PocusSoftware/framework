local config = require('addons.carfootball.config.shared')
local serverConfig = require('addons.carfootball.config.server')
local field = require('addons.carfootball.shared.field')
local carfootball = require('addons.carfootball.shared.components')

local games = core.game
local ecsCore = lib.ecs.core

local CreateObjectNoOffset = CreateObjectNoOffset
local DoesEntityExist = DoesEntityExist
local NetworkGetNetworkIdFromEntity = NetworkGetNetworkIdFromEntity
local SetEntityOrphanMode = SetEntityOrphanMode
local SetEntityRoutingBucket = SetEntityRoutingBucket

local FIELD <const> = config.CarFootball
local SETTINGS <const> = serverConfig.CarFootball
local BALL_CREATE_TIMEOUT <const> = SETTINGS.ballCreateTimeout * 1000
local LATE_BALL_GRACE <const> = 15000 ---@type integer ms a ball that was slow to exist is still watched for
local BALL_HASH <const> = joaat(FIELD.ball) & 0xFFFFFFFF
local BALL_DROP_HEIGHT <const> = 2.0
local ORPHAN_KEEP_ENTITY <const> = 2
local FALL_HEIGHT <const> = FIELD.center.z - FIELD.fallDepth
local DROP_POINT <const> = field.toWorld(0.0, 0.0, BALL_DROP_HEIGHT)

local balls = {}

---@param ctx EcsContext
function balls.destroyAll(ctx)
    local store = ctx.view(carfootball.Ball)
    for i = 1, store.count do
        ctx.destroy(store.entity[i])
    end
end

---@param ctx EcsContext
function balls.pauseClock(ctx)
    local match = ctx.resource(carfootball.Match)
    if match.endsAt ~= 0 then
        ctx.setResource(carfootball.Match, 'pausedTimeLeft', math.max(match.endsAt - ctx.now, 0))
        ctx.setResource(carfootball.Match, 'endsAt', 0)
    end
end

---@type EcsSystemSpec
balls.detectGoals = {
    name = 'DetectGoals',
    query = { with = { carfootball.Ball, ecsCore.Position } },
    reads = { ecsCore.Position },
    resources = { read = { carfootball.Match } },
    emits = { carfootball.GoalScored },
    run = function(ctx)
        local match = ctx.resource(carfootball.Match)
        if not carfootball.inPlay(match.phase) or not match.ballInPlay then return end

        local positions = ctx.view(ecsCore.Position)
        for i = 1, ctx.count do
            local slot = positions.slot[ctx.entities[i]]
            local x, y, z = positions.x[slot], positions.y[slot], positions.z[slot]
            local goalOf = field.goalAt(x, y, z)
            if goalOf then
                ctx.emit(carfootball.GoalScored, goalOf == 'a' and 'b' or 'a', vec3(x, y, z))
                return
            end
        end
    end,
}

---@type EcsSystemSpec
balls.detectBallFalls = {
    name = 'DetectBallFalls',
    query = { with = { carfootball.Ball, ecsCore.Position } },
    reads = { ecsCore.Position },
    resources = { read = { carfootball.Match } },
    emits = { carfootball.BallFell },
    run = function(ctx)
        local match = ctx.resource(carfootball.Match)
        if not carfootball.inPlay(match.phase) or not match.ballInPlay then return end

        local positions = ctx.view(ecsCore.Position)
        for i = 1, ctx.count do
            if positions.z[positions.slot[ctx.entities[i]]] < FALL_HEIGHT then
                ctx.emit(carfootball.BallFell)
                return
            end
        end
    end,
}

---@type EcsSystemSpec
balls.detectBallVanished = {
    name = 'DetectBallVanished',
    query = { removed = { carfootball.Ball } },
    resources = { read = { carfootball.Match } },
    emits = { carfootball.BallVanished },
    run = function(ctx)
        if ctx.count > 0 and ctx.resource(carfootball.Match).ballInPlay then
            ctx.emit(carfootball.BallVanished)
        end
    end,
}

---@type EcsSystemSpec
balls.createBall = {
    name = 'CreateBall',
    phase = 'write',
    receives = { carfootball.KickoffDelayPassed },
    writes = { carfootball.BallPending },
    resources = { write = { carfootball.Match } },
    run = function(ctx)
        local passed = ctx.received(carfootball.KickoffDelayPassed)
        if passed.count == 0 then return end

        local match = ctx.resource(carfootball.Match)
        for i = 1, passed.count do
            local kickoffId = passed.kickoffId[i]
            if kickoffId == match.kickoffId and carfootball.inPlay(match.phase) then
                match.ballAttempts += 1
                local handle = CreateObjectNoOffset(BALL_HASH, DROP_POINT.x, DROP_POINT.y, DROP_POINT.z, true, true, false)
                ctx.spawn({ [carfootball.BallPending] = { handle = handle, kickoffId = kickoffId, createdAt = ctx.now } })
            end
        end
    end,
}

---@type EcsSystemSpec
balls.resolvePendingBalls = {
    name = 'ResolvePendingBalls',
    phase = 'write',
    after = { 'CreateBall' },
    schedules = { carfootball.KickoffDelayPassed },
    query = { with = { carfootball.BallPending } },
    writes = { carfootball.BallPending, carfootball.Ball, ecsCore.GameObject },
    resources = { read = { ecsCore.Game }, write = { carfootball.Match } },
    run = function(ctx)
        local match = ctx.resource(carfootball.Match)
        local store = ctx.view(carfootball.BallPending) --[[@as CarFootballBallPendingStore]]

        for i = 1, ctx.count do
            local pending = ctx.entities[i]
            local slot = store.slot[pending]
            local handle = store.handle[slot]
            local exists = DoesEntityExist(handle)

            if store.failed[slot] or store.kickoffId[slot] ~= match.kickoffId then
                if exists or ctx.now >= store.createdAt[slot] + BALL_CREATE_TIMEOUT + LATE_BALL_GRACE then
                    ctx.destroy(pending)
                end
            elseif exists then
                local gameId = ctx.resource(ecsCore.Game).id
                SetEntityOrphanMode(handle, ORPHAN_KEEP_ENTITY)
                SetEntityRoutingBucket(handle, games.getBucket(gameId) --[[@as integer]])
                store.adopted[slot] = true
                ctx.spawn({
                    [carfootball.Ball] = { netId = NetworkGetNetworkIdFromEntity(handle) },
                    [ecsCore.GameObject] = { handle = handle },
                })
                ctx.destroy(pending)

                match.ballInPlay = true
                if match.phase ~= carfootball.Phase.overtime and match.hasTimeLimit then
                    ctx.setResource(carfootball.Match, 'endsAt', ctx.now + match.pausedTimeLeft)
                end
            elseif ctx.now - store.createdAt[slot] >= BALL_CREATE_TIMEOUT then
                print(('carfootball: failed to create ball %s for game %s'):format(FIELD.ball, ctx.resource(ecsCore.Game).id))
                store.failed[slot] = true
                if match.ballAttempts < SETTINGS.ballCreateAttempts then
                    -- Retry only the ball. Keep the existing kickoff and late-handle cleanup.
                    ctx.emitAfter(0, carfootball.KickoffDelayPassed, match.kickoffId)
                else
                    ctx.setResource(carfootball.Match, 'phase', carfootball.Phase.finished)
                    games.endGame(ctx.resource(ecsCore.Game).id, {
                        notify = { title = lib.locale('carfootball.match_ended_title'), description = lib.locale('carfootball.ball_failed'), type = 'error' },
                    })
                    return
                end
            end
        end
    end,
}

return balls
