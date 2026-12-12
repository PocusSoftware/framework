local serverConfig = require('addons.prophunt.config.server')
local prophunt = require('addons.prophunt.shared.components')

local games = core.game
local ecsCore = lib.ecs.core
local Phase = prophunt.Phase

local SETTINGS <const> = serverConfig.Prophunt
local ROUNDS <const> = SETTINGS.rounds
local HIDE_TIME <const> = SETTINGS.hideTime * 1000
local SEEK_TIME <const> = SETTINGS.seekTime * 1000
local RESPAWN_DELAY <const> = SETTINGS.respawnDelay * 1000

---@type EcsSystemSpec
local endRound = {
    name = 'EndRound',
    phase = 'apply',
    receives = { ecsCore.RoundEnded },
    query = { with = { prophunt.Score } },
    writes = { prophunt.Disguise, prophunt.Found, prophunt.Decoy },
    resources = { write = { prophunt.Round } },
    run = function(ctx)
        if ctx.received(ecsCore.RoundEnded).count == 0 then return end

        for i = 1, ctx.count do
            local entity = ctx.entities[i]
            if ctx.has(entity, prophunt.Disguise) then
                ctx.remove(entity, prophunt.Disguise)
            end
            if ctx.has(entity, prophunt.Decoy) then ctx.remove(entity, prophunt.Decoy) end
            if ctx.has(entity, prophunt.Found) then
                ctx.remove(entity, prophunt.Found)
            end
        end

        ctx.setResource(prophunt.Round, 'phase', Phase.intermission)
        ctx.setResource(prophunt.Round, 'hideEndsAt', 0)
        ctx.setResource(prophunt.Round, 'endsAt', 0)
    end,
}

---@type EcsSystemSpec
local startRound = {
    name = 'StartRound',
    phase = 'apply',
    after = { 'EndRound' },
    receives = { ecsCore.RoundStarted },
    schedules = { prophunt.HideEnded },
    resources = { write = { prophunt.Round } },
    run = function(ctx)
        local started = ctx.received(ecsCore.RoundStarted)
        for i = 1, started.count do
            local at, number = started.at[i], started.round[i]
            local round = ctx.resource(prophunt.Round) --[[@as ProphuntRound]]
            round.allFound = false
            round.startedAt = at
            ctx.setResource(prophunt.Round, 'number', number)
            ctx.setResource(prophunt.Round, 'rounds', ROUNDS)
            ctx.setResource(prophunt.Round, 'phase', Phase.hiding)
            ctx.setResource(prophunt.Round, 'hideEndsAt', at + HIDE_TIME)
            ctx.setResource(prophunt.Round, 'endsAt', SEEK_TIME > 0 and at + HIDE_TIME + SEEK_TIME or 0)
            ctx.emitAfter(at + HIDE_TIME - ctx.now, prophunt.HideEnded, number)
        end
    end,
}

---@type EcsSystemSpec
local releaseHunters = {
    name = 'ReleaseHunters',
    phase = 'apply',
    after = { 'StartRound' },
    receives = { prophunt.HideEnded },
    writes = { prophunt.Cooldowns, prophunt.Disguise },
    resources = { write = { prophunt.Round } },
    run = function(ctx)
        local ended = ctx.received(prophunt.HideEnded)
        if ended.count == 0 then return end

        local round = ctx.resource(prophunt.Round) --[[@as ProphuntRound]]
        local current = false
        for i = 1, ended.count do
            if ended.round[i] == round.number and round.phase == Phase.hiding then current = true end
        end
        if not current then return end

        round.autoReadyAt = ctx.now
        ctx.setResource(prophunt.Round, 'phase', Phase.seeking)
        local cooldowns = ctx.view(prophunt.Cooldowns) --[[@as ProphuntCooldownsStore]]
        for i = 1, cooldowns.count do
            cooldowns.tauntSound[i] = 0
        end

        local disguises = ctx.view(prophunt.Disguise) --[[@as ProphuntDisguiseStore]]
        local interval = SETTINGS.autoTauntInterval * 1000
        local spacing = math.min(1500, interval // math.max(1, disguises.count --[[@as integer]]))
        for i = 1, disguises.count do
            ctx.set(disguises.entity[i], prophunt.Disguise, 'nextCallAt', ctx.now + interval - (i - 1) * spacing)
        end
    end,
}

---@type EcsSystemSpec
local endRoundWhenDue = {
    name = 'EndRoundWhenDue',
    phase = 'apply',
    receives = { prophunt.RoundEndDue },
    resources = { read = { prophunt.Round, ecsCore.Game } },
    run = function(ctx)
        local due = ctx.received(prophunt.RoundEndDue)
        if due.count == 0 then return end

        local round = ctx.resource(prophunt.Round) --[[@as ProphuntRound]]
        for i = 1, due.count do
            if due.round[i] == round.number and (round.phase == Phase.hiding or round.phase == Phase.seeking) then
                games.endRound(ctx.resource(ecsCore.Game).id)
                return
            end
        end
    end,
}

---@type EcsSystemSpec
local concludeRound = {
    name = 'ConcludeRound',
    phase = 'apply',
    receives = { ecsCore.RoundEnded },
    reads = { ecsCore.Player },
    writes = { prophunt.Score },
    resources = { read = { prophunt.Round, ecsCore.Game } },
    run = function(ctx)
        local ended = ctx.received(ecsCore.RoundEnded)
        if ended.count == 0 then return end

        local gameId = ctx.resource(ecsCore.Game).id
        local side = ctx.resource(prophunt.Round).allFound and 'hunters' or 'props'
        local winners = games.getTeamPlayers(gameId, side) or {}
        for i = 1, #winners do
            local entity = ctx.find(ecsCore.Player, 'serverId', winners[i])
            if entity and ctx.has(entity, prophunt.Score) then
                ctx.set(entity, prophunt.Score, 'wins', ctx.read(entity, prophunt.Score, 'wins') + 1)
            end
        end

        if ended.round[ended.count] >= ROUNDS then return end

        local players = games.getPlayers(gameId) or {}
        for i = 1, #players do
            local player = players[i]
            games.setTeam(player, games.getTeam(player) == 'hunters' and 'props' or 'hunters')
        end
    end,
}

---@type EcsSystemSpec
local scheduleRespawns = {
    name = 'ScheduleRespawns',
    phase = 'apply',
    receives = { ecsCore.PlayerDied },
    schedules = { prophunt.RespawnDue },
    resources = { read = { prophunt.Round } },
    run = function(ctx)
        local died = ctx.received(ecsCore.PlayerDied)
        if died.count == 0 then return end

        local round = ctx.resource(prophunt.Round)
        for i = 1, died.count do
            local entity = died.entity[i]
            if entity and died.at[i] >= round.startedAt then
                ctx.emitAfter(died.at[i] + RESPAWN_DELAY - ctx.now, prophunt.RespawnDue, entity, round.number)
            end
        end
    end,
}

---@type EcsSystemSpec
local respawnPlayers = {
    name = 'RespawnPlayers',
    phase = 'apply',
    after = { 'ScheduleRespawns' },
    receives = { prophunt.RespawnDue },
    reads = { ecsCore.Player },
    resources = { read = { prophunt.Round, ecsCore.Game } },
    run = function(ctx)
        local due = ctx.received(prophunt.RespawnDue)
        if due.count == 0 then return end

        local round = ctx.resource(prophunt.Round) --[[@as ProphuntRound]]
        local gameId = ctx.resource(ecsCore.Game).id
        for i = 1, due.count do
            local entity = due.player[i]
            local player = entity and due.round[i] == round.number and round.phase ~= Phase.intermission and ctx.read(entity, ecsCore.Player, 'serverId')
            if player then
                games.respawn(gameId, player)
            end
        end
    end,
}

---@param gameId integer
local function checkTeams(gameId)
    local hunters = games.getTeamPlayers(gameId, 'hunters') or {}
    local list = games.getTeamPlayers(gameId, 'props') or {}
    if #hunters == 0 or #list == 0 then
        games.endGame(gameId, {
            notify = { title = lib.locale('prophunt.match_ended_title'), description = lib.locale('prophunt.match_ended'), type = 'error' },
        })
    end
end

---@type EcsSystemSpec
local endAbandonedMatch = {
    name = 'EndAbandonedMatch',
    phase = 'apply',
    receives = { ecsCore.PlayerLeft },
    resources = { read = { prophunt.Round, ecsCore.Game } },
    run = function(ctx)
        if ctx.received(ecsCore.PlayerLeft).count == 0 or ctx.resource(prophunt.Round).number == 0 then return end

        local gameId = ctx.resource(ecsCore.Game).id
        checkTeams(gameId)
    end,
}

---@type EcsSystemSpec
local finishMatch = {
    name = 'FinishMatch',
    phase = 'apply',
    after = { 'ConcludeRound' },
    receives = { ecsCore.MatchEnded },
    reads = { ecsCore.Player, prophunt.Score },
    resources = { read = { ecsCore.Game } },
    run = function(ctx)
        if ctx.received(ecsCore.MatchEnded).count == 0 then return end

        local gameId = ctx.resource(ecsCore.Game).id
        local scores = {}
        for _, player in ipairs(games.getPlayers(gameId) or {}) do
            local entity = ctx.find(ecsCore.Player, 'serverId', player)
            scores[player] = entity and ctx.read(entity, prophunt.Score, 'wins') or 0
        end

        local best, winners = 0, {}
        for player, wins in pairs(scores) do
            if wins > best then
                best, winners = wins, { player }
            elseif wins == best and best > 0 then
                winners[#winners + 1] = player
            end
        end

        local draw = #winners ~= 1
        local isMatchWinner = {}
        for i = 1, #winners do
            isMatchWinner[winners[i]] = true
        end

        games.endGame(gameId, {
            winners = not draw and winners or nil,
            draw = draw,
            positions = games.positionsFrom(scores),
            notify = function(player)
                if draw then
                    return { title = lib.locale('prophunt.draw_title'), description = lib.locale('prophunt.draw'), type = 'info' }
                end
                if isMatchWinner[player] then
                    return { title = lib.locale('prophunt.won_title'), description = lib.locale('prophunt.won', best), type = 'success' }
                end
                return { title = lib.locale('prophunt.lost_title'), description = lib.locale('prophunt.lost', GetPlayerName(tostring(winners[1]))), type = 'error' }
            end,
        })
    end,
}

return {
    endRound = endRound,
    startRound = startRound,
    releaseHunters = releaseHunters,
    endRoundWhenDue = endRoundWhenDue,
    concludeRound = concludeRound,
    finishMatch = finishMatch,
    scheduleRespawns = scheduleRespawns,
    respawnPlayers = respawnPlayers,
    checkTeams = checkTeams,
    endAbandonedMatch = endAbandonedMatch,
}
