local serverConfig = require('addons.sumo.config.server')
local config = require('addons.sumo.config.shared')
local sumo = require('addons.sumo.shared.components')

local games = core.game
local ecsCore = lib.ecs.core
local Phase = sumo.Phase

local SETTINGS <const> = serverConfig.Sumo
local SUDDEN_DEATH <const> = config.Sumo.suddenDeath
local CENTER <const> = config.Sumo.center
local ROUNDS <const> = SETTINGS.rounds
local WINS_NEEDED <const> = ROUNDS // 2 + 1
local ROUND_DURATION <const> = SETTINGS.roundDuration * 1000
local CHECKPOINT_MS <const> = config.Sumo.checkpointSeconds * 1000
local REMIX_DURATION <const> = #config.Sumo.checkpoints * CHECKPOINT_MS
local ROUND_END_DELAY <const> = SETTINGS.roundEndDelay * 1000
local ZONE_DURATION <const> = (SUDDEN_DEATH.shrinkTime + SETTINGS.overtime) * 1000

---@type EcsSystemSpec
local beginRounds = {
    name = 'BeginRounds',
    after = { 'AddFighters', 'MarkFightersReady' },
    receives = { ecsCore.GameStarted, sumo.NextRoundDue },
    query = { with = { sumo.Fighter } },
    writes = { sumo.Alive, sumo.Ready },
    resources = { write = { sumo.Match } },
    emits = { sumo.RoundBegan },
    schedules = { sumo.RoundTimeUp },
    run = function(ctx)
        local started, due = ctx.received(ecsCore.GameStarted), ctx.received(sumo.NextRoundDue)
        ---@type integer
        local at
        if started.count > 0 then
            at = started.at[1]
        elseif due.count > 0 then
            at = ctx.now
        else
            return
        end

        local match = ctx.resource(sumo.Match)
        if match.phase ~= Phase.waiting and match.phase ~= Phase.intermission then return end

        local round = match.round + 1
        local duration = match.remix and REMIX_DURATION or ROUND_DURATION
        ctx.setResource(sumo.Match, 'checkpoint', match.remix and 1 or 0)
        ctx.setResource(sumo.Match, 'checkpointAt', match.remix and at + CHECKPOINT_MS or 0)
        ctx.setResource(sumo.Match, 'phase', Phase.fighting)
        ctx.setResource(sumo.Match, 'round', round)
        ctx.setResource(sumo.Match, 'rounds', ROUNDS)
        ctx.setResource(sumo.Match, 'zoneStartedAt', 0)
        ctx.setResource(sumo.Match, 'endsAt', duration > 0 and at + duration or 0)

        for i = 1, ctx.count do
            local fighter = ctx.entities[i]
            ctx.add(fighter, sumo.Alive)
            if ctx.has(fighter, sumo.Ready) then
                ctx.remove(fighter, sumo.Ready)
            end
        end

        ctx.emit(sumo.RoundBegan, round)
        if duration > 0 then
            ctx.emitAfter(at + duration - ctx.now, sumo.RoundTimeUp, round)
        end
    end,
}

---@type EcsSystemSpec
local startSuddenDeath = {
    name = 'StartSuddenDeath',
    after = { 'BeginRounds', 'DetectRingExits' },
    receives = { sumo.RoundTimeUp },
    resources = { write = { sumo.Match } },
    run = function(ctx)
        local timeUp = ctx.received(sumo.RoundTimeUp)
        if timeUp.count == 0 then return end

        local match = ctx.resource(sumo.Match)
        for i = 1, timeUp.count do
            if match.phase == Phase.fighting and match.round == timeUp.round[i] then
                ctx.setResource(sumo.Match, 'phase', Phase.suddenDeath)
                ctx.setResource(sumo.Match, 'zoneStartedAt', ctx.now)
                ctx.setResource(sumo.Match, 'endsAt', ctx.now + ZONE_DURATION)
            end
        end
    end,
}

---@type EcsSystemSpec
local respawnFighters = {
    name = 'RespawnFighters',
    phase = 'apply',
    receives = { sumo.RoundBegan },
    query = { with = { sumo.Fighter, ecsCore.Player } },
    reads = { ecsCore.Player },
    resources = { read = { ecsCore.Game } },
    run = function(ctx)
        if ctx.received(sumo.RoundBegan).count == 0 then return end

        local gameId = ctx.resource(ecsCore.Game).id
        local players = ctx.view(ecsCore.Player)
        for i = 1, ctx.count do
            games.respawn(gameId, players.serverId[players.slot[ctx.entities[i]]])
        end
    end,
}

---@type EcsSystemSpec
local applyEliminations = {
    name = 'ApplyEliminations',
    phase = 'apply',
    after = { 'RespawnFighters' },
    receives = { sumo.RingLeft, ecsCore.PlayerDied, sumo.RoundBegan },
    reads = { ecsCore.Player },
    writes = { sumo.Alive, sumo.Ready },
    resources = { read = { sumo.Match, ecsCore.Game } },
    emits = { sumo.FighterEliminated },
    run = function(ctx)
        local left, died = ctx.received(sumo.RingLeft), ctx.received(ecsCore.PlayerDied)
        if left.count + died.count == 0 then return end
        if ctx.received(sumo.RoundBegan).count > 0 then return end

        local phase = ctx.resource(sumo.Match).phase
        local fighting = phase == Phase.fighting or phase == Phase.suddenDeath
        if not fighting and phase ~= Phase.waiting then return end

        local gameId = ctx.resource(ecsCore.Game).id
        ---@type table<EcsEntity, boolean>
        local handled = {}

        local function handle(fighter, player, leftRing)
            if not fighter or handled[fighter] then return end

            if fighting then
                if not ctx.has(fighter, sumo.Alive) then return end

                handled[fighter] = true
                local ped = GetPlayerPed(tostring(player))
                local vehicle = ped ~= 0 and GetVehiclePedIsIn(ped, false) or 0
                if vehicle ~= 0 then games.deleteVehicle(gameId, vehicle) end
                ctx.remove(fighter, sumo.Alive)
                if ctx.has(fighter, sumo.Ready) then
                    ctx.remove(fighter, sumo.Ready)
                end
                ctx.emit(sumo.FighterEliminated, fighter)
            else
                handled[fighter] = true
                if leftRing and ctx.has(fighter, sumo.Ready) then
                    ctx.remove(fighter, sumo.Ready)
                end
                games.respawn(gameId, player)
            end
        end

        for i = 1, left.count do
            local fighter = left.fighter[i]
            handle(fighter, fighter and ctx.read(fighter, ecsCore.Player, 'serverId'), true)
        end
        for i = 1, died.count do
            handle(died.entity[i], died.player[i], false)
        end
    end,
}

---@type EcsSystemSpec
local endMatchWhenAlone = {
    name = 'EndMatchWhenAlone',
    phase = 'apply',
    after = { 'ApplyEliminations' },
    receives = { ecsCore.PlayerLeft },
    resources = { read = { ecsCore.Game }, write = { sumo.Match } },
    run = function(ctx)
        if ctx.received(ecsCore.PlayerLeft).count == 0 or ctx.resource(sumo.Match).phase == Phase.finished then return end

        local gameId = ctx.resource(ecsCore.Game).id
        local players = games.getPlayers(gameId) or {}
        if #players >= 2 then return end

        ctx.setResource(sumo.Match, 'phase', Phase.finished)
        games.endGame(gameId, {
            notify = { title = lib.locale('sumo.match_ended_title'), description = lib.locale('sumo.match_ended'), type = 'error' },
        })
    end,
}

---@param ctx EcsContext
---@return EcsEntity | false
local function closestSurvivor(ctx)
    local positions = ctx.view(ecsCore.Position)
    local best = math.huge
    local winner = false ---@type EcsEntity | false
    for i = 1, ctx.count do
        local fighter = ctx.entities[i]
        local slot = positions.slot[fighter]
        if slot and ctx.has(fighter, sumo.Ready) and ctx.has(fighter, ecsCore.HasPed) then
            local dx, dy = positions.x[slot] - CENTER.x, positions.y[slot] - CENTER.y
            local distance = math.floor(math.sqrt(dx * dx + dy * dy) * 100 + 0.5)
            if distance < best then
                best, winner = distance, fighter
            elseif distance == best then
                winner = false
            end
        end
    end
    return winner
end

---@type EcsSystemSpec
local decideRound = {
    name = 'DecideRound',
    phase = 'apply',
    after = { 'EndMatchWhenAlone' },
    receives = { sumo.FighterEliminated, ecsCore.PlayerLeft },
    query = { with = { sumo.Fighter, sumo.Alive, ecsCore.Player } },
    reads = { ecsCore.Position },
    resources = { read = { sumo.Match } },
    emits = { sumo.RoundDecided },
    run = function(ctx)
        local match = ctx.resource(sumo.Match)
        if match.phase ~= Phase.fighting and match.phase ~= Phase.suddenDeath then return end
        local expired = match.phase == Phase.suddenDeath and ctx.now >= match.endsAt
        if not expired and ctx.received(sumo.FighterEliminated).count + ctx.received(ecsCore.PlayerLeft).count == 0 then return end

        if ctx.count <= 1 then
            ctx.emit(sumo.RoundDecided, match.round, ctx.entities[1] or false)
        elseif expired then
            ctx.emit(sumo.RoundDecided, match.round, closestSurvivor(ctx))
        end
    end,
}

---@param ctx EcsContext
---@param gameId integer
local function finishMatch(ctx, gameId)
    local store = ctx.view(sumo.Fighter)
    local players = ctx.view(ecsCore.Player)

    ---@type integer, integer[], table<integer, integer>
    local best, winners, scores = 0, {}, {}
    for i = 1, ctx.count do
        local fighter = ctx.entities[i]
        local player = players.serverId[players.slot[fighter]]
        local wins = store.wins[store.slot[fighter]]
        scores[player] = wins
        if wins > best then
            best, winners = wins, { player }
        elseif wins == best and best > 0 then
            winners[#winners + 1] = player
        end
    end

    local isWinner = lib.set(winners)

    games.endGame(gameId, {
        winners = #winners > 0 and winners or nil,
        draw = #winners == 0,
        positions = games.positionsFrom(scores),
        notify = function(player)
            if isWinner[player] then
                return { title = lib.locale('sumo.won_title'), description = lib.locale('sumo.won'), type = 'success' }
            end
            if #winners > 0 then
                return { title = lib.locale('sumo.lost_title'), description = lib.locale('sumo.lost', GetPlayerName(tostring(winners[1]))), type = 'error' }
            end
            return { title = lib.locale('sumo.lost_title'), description = lib.locale('sumo.draw'), type = 'info' }
        end,
    })
end

---@type EcsSystemSpec
local endRound = {
    name = 'EndRound',
    phase = 'apply',
    after = { 'DecideRound' },
    receives = { sumo.RoundDecided },
    query = { with = { sumo.Fighter, ecsCore.Player } },
    reads = { ecsCore.Player },
    writes = { sumo.Fighter },
    resources = { read = { ecsCore.Game }, write = { sumo.Match } },
    schedules = { sumo.NextRoundDue },
    run = function(ctx)
        local decided = ctx.received(sumo.RoundDecided)
        if decided.count == 0 then return end

        local match = ctx.resource(sumo.Match)
        for i = 1, decided.count do
            local phase = match.phase
            if (phase == Phase.fighting or phase == Phase.suddenDeath) and match.round == decided.round[i] then
                local gameId = ctx.resource(ecsCore.Game).id
                local winner = decided.winner[i]
                local winnerId = winner and ctx.read(winner, ecsCore.Player, 'serverId')
                local wins = 0

                ctx.setResource(sumo.Match, 'zoneStartedAt', 0)
                ctx.setResource(sumo.Match, 'endsAt', 0)

                if winnerId then
                    local store = ctx.view(sumo.Fighter)
                    wins = store.wins[store.slot[winner]] + 1
                    ctx.set(winner, sumo.Fighter, 'wins', wins)
                end

                if wins >= WINS_NEEDED or match.round >= ROUNDS then
                    ctx.setResource(sumo.Match, 'phase', Phase.finished)
                    finishMatch(ctx, gameId)
                    return
                end

                ctx.setResource(sumo.Match, 'phase', Phase.intermission)
                ctx.setResource(sumo.Match, 'endsAt', ctx.now + ROUND_END_DELAY)
                games.emit(gameId, lib.CLIENT_EVENT.SUMO_SHOW_ROUND_RESULT, { winner = winnerId or nil })
                ctx.emitAfter(ROUND_END_DELAY, sumo.NextRoundDue)
                return
            end
        end
    end,
}

return {
    systems = { beginRounds, startSuddenDeath, respawnFighters, applyEliminations, endMatchWhenAlone, decideRound, endRound },
}
