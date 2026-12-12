local serverConfig = require('addons.carfootball.config.server')
local carfootball = require('addons.carfootball.shared.components')
local balls = require('addons.carfootball.server.ball')

local games = core.game
local ecsCore = lib.ecs.core

local SETTINGS <const> = serverConfig.CarFootball
local MATCH_DURATION <const> = SETTINGS.matchDuration * 1000
local GOAL_DELAY <const> = SETTINGS.goalDelay * 1000
local KICKOFF_DELAY <const> = SETTINGS.kickoffDelay * 1000

---@param ctx EcsContext
---@param gameId integer
local function syncScores(ctx, gameId)
    ctx.setResource(carfootball.Score, 'teamA', games.getTeamScore(gameId, 'a') or 0)
    ctx.setResource(carfootball.Score, 'teamB', games.getTeamScore(gameId, 'b') or 0)
end

---@type EcsSystemSpec
local detectTimeUp = {
    name = 'DetectTimeUp',
    resources = { read = { carfootball.Match } },
    emits = { carfootball.TimeRanOut },
    run = function(ctx)
        local match = ctx.resource(carfootball.Match)
        if carfootball.inPlay(match.phase) and match.endsAt ~= 0 and ctx.now >= match.endsAt then
            ctx.emit(carfootball.TimeRanOut)
        end
    end,
}

---@type EcsSystemSpec
local handlePlayerLeft = {
    name = 'HandlePlayerLeft',
    phase = 'apply',
    receives = { ecsCore.PlayerLeft },
    resources = { read = { ecsCore.Game } },
    run = function(ctx)
        if ctx.received(ecsCore.PlayerLeft).count == 0 then return end

        local gameId = ctx.resource(ecsCore.Game).id
        local teamA, teamB = games.getTeamPlayers(gameId, 'a') or {}, games.getTeamPlayers(gameId, 'b') or {}
        if #teamA == 0 or #teamB == 0 then
            games.endGame(gameId, {
                notify = { title = lib.locale('carfootball.match_ended_title'), description = lib.locale('carfootball.match_ended'), type = 'error' },
            })
        end
    end,
}

---@type EcsSystemSpec
local startMatch = {
    name = 'StartMatch',
    phase = 'apply',
    receives = { ecsCore.GameStarted },
    resources = { write = { carfootball.Match } },
    emits = { carfootball.KickoffDue },
    run = function(ctx)
        if ctx.received(ecsCore.GameStarted).count == 0 then return end

        if ctx.resource(carfootball.Match).phase ~= carfootball.Phase.waiting then return end

        ctx.setResource(carfootball.Match, 'phase', carfootball.Phase.playing)
        ctx.setResource(carfootball.Match, 'hasTimeLimit', MATCH_DURATION > 0)
        ctx.setResource(carfootball.Match, 'pausedTimeLeft', MATCH_DURATION)
        ctx.emit(carfootball.KickoffDue)
    end,
}

---@type EcsSystemSpec
local handleTimeUp = {
    name = 'HandleTimeUp',
    phase = 'apply',
    after = { 'StartMatch' },
    receives = { carfootball.TimeRanOut },
    resources = { read = { ecsCore.Game }, write = { carfootball.Match } },
    emits = { carfootball.MatchDecided },
    run = function(ctx)
        if ctx.received(carfootball.TimeRanOut).count == 0 then return end
        if ctx.resource(carfootball.Match).phase ~= carfootball.Phase.playing then return end

        local gameId = ctx.resource(ecsCore.Game).id
        local scoreA, scoreB = games.getTeamScore(gameId, 'a') or 0, games.getTeamScore(gameId, 'b') or 0
        if scoreA ~= scoreB then
            ctx.emit(carfootball.MatchDecided, scoreA > scoreB and 'a' or 'b')
            return
        end

        ctx.setResource(carfootball.Match, 'phase', carfootball.Phase.overtime)
        ctx.setResource(carfootball.Match, 'endsAt', 0)
    end,
}

---@type EcsSystemSpec
local scoreGoals = {
    name = 'ScoreGoals',
    phase = 'apply',
    after = { 'HandleTimeUp' },
    receives = { carfootball.GoalScored },
    reads = { carfootball.Ball },
    resources = { read = { ecsCore.Game }, write = { carfootball.Match, carfootball.Score } },
    schedules = { carfootball.GoalDelayPassed },
    run = function(ctx)
        local goals = ctx.received(carfootball.GoalScored)
        if goals.count == 0 then return end

        local match = ctx.resource(carfootball.Match)
        if not carfootball.inPlay(match.phase) or not match.ballInPlay then return end
        if match.endsAt ~= 0 and ctx.now >= match.endsAt then return end

        local gameId = ctx.resource(ecsCore.Game).id
        local team = goals.team[1]
        local kickoffId = match.kickoffId + 1
        match.kickoffId = kickoffId
        match.ballInPlay = false

        balls.pauseClock(ctx)
        games.addTeamScore(gameId, team, 1)
        syncScores(ctx, gameId)
        balls.destroyAll(ctx)

        games.emit(gameId, lib.CLIENT_EVENT.ROCKET_CELEBRATE_GOAL, { team = team, coords = goals.coords[1] })
        ctx.emitAfter(GOAL_DELAY, carfootball.GoalDelayPassed, kickoffId, team)
    end,
}

---@type EcsSystemSpec
local concludeGoals = {
    name = 'ConcludeGoals',
    phase = 'apply',
    after = { 'ScoreGoals' },
    receives = { carfootball.GoalDelayPassed },
    resources = { read = { carfootball.Match } },
    emits = { carfootball.MatchDecided, carfootball.KickoffDue },
    run = function(ctx)
        local passed = ctx.received(carfootball.GoalDelayPassed)
        if passed.count == 0 then return end

        local match = ctx.resource(carfootball.Match)
        for i = 1, passed.count do
            if passed.kickoffId[i] == match.kickoffId then
                if match.phase == carfootball.Phase.overtime then
                    ctx.emit(carfootball.MatchDecided, passed.team[i])
                else
                    ctx.emit(carfootball.KickoffDue)
                end
                return
            end
        end
    end,
}

---@type EcsSystemSpec
local finishMatch = {
    name = 'FinishMatch',
    phase = 'apply',
    after = { 'ConcludeGoals' },
    receives = { carfootball.MatchDecided },
    reads = { carfootball.Ball },
    resources = { read = { ecsCore.Game }, write = { carfootball.Match } },
    run = function(ctx)
        local decided = ctx.received(carfootball.MatchDecided)
        if decided.count == 0 then return end

        local match = ctx.resource(carfootball.Match)
        if not carfootball.inPlay(match.phase) then return end

        ctx.setResource(carfootball.Match, 'phase', carfootball.Phase.finished)
        match.kickoffId += 1
        match.ballInPlay = false
        balls.destroyAll(ctx)

        local gameId = ctx.resource(ecsCore.Game).id
        local team = decided.winnerTeam[1] ~= '' and decided.winnerTeam[1] or nil
        local scoreA, scoreB = games.getTeamScore(gameId, 'a') or 0, games.getTeamScore(gameId, 'b') or 0
        local winners = team and table.clone(games.getTeamPlayers(gameId, team) or {}) or nil

        games.endGame(gameId, {
            winners = winners,
            draw = team == nil,
            notify = function(player)
                local ownTeam = games.getTeam(player)
                local own, other = scoreA, scoreB
                if ownTeam == 'b' then own, other = scoreB, scoreA end

                if team == nil then
                    return { title = lib.locale('carfootball.draw_title'), description = lib.locale('carfootball.score', own, other), type = 'info' }
                end
                if ownTeam == team then
                    return { title = lib.locale('carfootball.won_title'), description = lib.locale('carfootball.score', own, other), type = 'success' }
                end
                return { title = lib.locale('carfootball.lost_title'), description = lib.locale('carfootball.score', own, other), type = 'error' }
            end,
        })
    end,
}

---@type EcsSystemSpec
local restartAfterBallLoss = {
    name = 'RestartAfterBallLoss',
    phase = 'apply',
    after = { 'FinishMatch' },
    receives = { carfootball.BallFell, carfootball.BallVanished },
    resources = { read = { carfootball.Match } },
    emits = { carfootball.KickoffDue },
    run = function(ctx)
        local fell, vanished = ctx.received(carfootball.BallFell), ctx.received(carfootball.BallVanished)
        if fell.count + vanished.count == 0 then return end

        local match = ctx.resource(carfootball.Match)
        if carfootball.inPlay(match.phase) and match.ballInPlay then
            ctx.emit(carfootball.KickoffDue)
        end
    end,
}

---@type EcsSystemSpec
local startKickoffs = {
    name = 'StartKickoffs',
    phase = 'apply',
    after = { 'RestartAfterBallLoss' },
    receives = { carfootball.KickoffDue },
    query = { with = { ecsCore.Player } },
    reads = { ecsCore.Player, carfootball.Ball },
    writes = { carfootball.OnField },
    resources = { read = { ecsCore.Game }, write = { carfootball.Match } },
    schedules = { carfootball.KickoffDelayPassed },
    run = function(ctx)
        if ctx.received(carfootball.KickoffDue).count == 0 then return end

        local match = ctx.resource(carfootball.Match)
        if not carfootball.inPlay(match.phase) then return end

        local kickoffId = match.kickoffId + 1
        match.kickoffId = kickoffId
        match.ballAttempts = 0
        match.ballInPlay = false
        balls.destroyAll(ctx)
        balls.pauseClock(ctx)

        local gameId = ctx.resource(ecsCore.Game).id
        local players = ctx.view(ecsCore.Player)
        for i = 1, ctx.count do
            local driver = ctx.entities[i]
            if ctx.has(driver, carfootball.OnField) then
                ctx.remove(driver, carfootball.OnField)
            end
            games.respawn(gameId, players.serverId[players.slot[driver]])
        end

        ctx.emitAfter(KICKOFF_DELAY, carfootball.KickoffDelayPassed, kickoffId)
    end,
}

return {
    detectTimeUp = detectTimeUp,
    systems = { handlePlayerLeft, startMatch, handleTimeUp, scoreGoals, concludeGoals, finishMatch, restartAfterBallLoss, startKickoffs },
}
