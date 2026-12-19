local config = require('addons.tron.config.shared')
local serverConfig = require('addons.tron.config.server')
local tron = require('addons.tron.shared.components')
local riders = require('addons.tron.server.riders')

local games = core.game
local ecsCore = lib.ecs.core

local TRON <const> = config.Tron
local SETTINGS <const> = serverConfig.Tron
local COLORS <const> = TRON.colors
local POWERUPS <const> = TRON.powerups
local LIVES <const> = SETTINGS.lives
local MATCH_DURATION <const> = SETTINGS.matchDuration * 1000
local RESPAWN_DELAY <const> = SETTINGS.respawnDelay * 1000
local RESPAWN_GRACE <const> = TRON.respawnGrace * 1000
local CRASH_TIMEOUT <const> = SETTINGS.crashTimeout * 1000
local CENTER_X <const>, CENTER_Y <const> = TRON.coords.x, TRON.coords.y

local setTag, clearTrail, alivePlayers = riders.setTag, riders.clearTrail, riders.alivePlayers

---@param ctx EcsContext
local function decideIfOver(ctx)
    if not tron.inPlay(ctx.resource(tron.MatchClock).phase) then return end
    local left = alivePlayers(ctx)
    if #left <= 1 then
        ctx.emit(tron.MatchDecided, left[1] or 0)
    end
end

---@type EcsSystemSpec
local detectZoneExits = {
    name = 'DetectZoneExits',
    after = { 'CollectPickups' },
    query = riders.RACING,
    reads = { ecsCore.Position },
    resources = { read = { tron.MatchClock } },
    emits = { tron.ZoneLeft },
    run = function(ctx)
        local startedAt = ctx.resource(tron.MatchClock).suddenDeathStartedAt
        if startedAt == 0 then return end

        local radius = tron.zoneRadius(ctx.now, startedAt)
        local radiusSq = radius * radius
        local positions = ctx.view(ecsCore.Position)

        for i = 1, ctx.count do
            local rider = ctx.entities[i]
            local p = positions.slot[rider]
            local dx, dy = positions.x[p] - CENTER_X, positions.y[p] - CENTER_Y
            if dx * dx + dy * dy > radiusSq then
                ctx.emit(tron.ZoneLeft, rider)
            end
        end
    end,
}

---@type EcsSystemSpec
local addRiders = {
    name = 'AddRiders',
    phase = 'apply',
    receives = { ecsCore.PlayerJoined },
    writes = { tron.Rider, tron.TrailBuilder },
    run = function(ctx)
        local joined = ctx.received(ecsCore.PlayerJoined)
        if joined.count == 0 then return end

        local store = ctx.view(tron.Rider)
        ---@type table<integer, boolean>
        local used = {}
        for i = 1, store.count do
            used[store.color[i]] = true
        end

        for i = 1, joined.count do
            local entity = joined.entity[i]
            if entity then
                local color = 1
                for candidate = 1, #COLORS do
                    if not used[candidate] then
                        color = candidate
                        break
                    end
                end
                used[color] = true
                ctx.add(entity, tron.Rider, { color = color, lives = LIVES })
                ctx.add(entity, tron.TrailBuilder)
            end
        end
    end,
}

---@type EcsSystemSpec
local removeRiders = {
    name = 'RemoveRiders',
    phase = 'apply',
    after = { 'AddRiders' },
    receives = { ecsCore.PlayerLeft },
    reads = { ecsCore.Player, tron.Rider },
    writes = { tron.TrailBuilder, tron.TrailSegment },
    resources = { read = { tron.MatchClock, ecsCore.Game } },
    emits = { tron.MatchDecided },
    run = function(ctx)
        local left = ctx.received(ecsCore.PlayerLeft)
        if left.count == 0 then return end

        local gameId = ctx.resource(ecsCore.Game).id
        for i = 1, left.count do
            local entity = left.entity[i]
            if entity and ctx.has(entity, tron.Rider) then
                clearTrail(ctx, entity)
            end
        end

        local players = games.getPlayers(gameId) or {}
        if #players < 2 then
            games.endGame(gameId, {
                notify = { title = lib.locale('tron.match_ended_title'), description = lib.locale('tron.match_ended'), type = 'error' },
            })
            return
        end

        decideIfOver(ctx)
    end,
}

---@type EcsSystemSpec
local startMatch = {
    name = 'StartMatch',
    phase = 'apply',
    after = { 'RemoveRiders' },
    receives = { ecsCore.GameStarted },
    query = { with = { tron.Rider } },
    writes = { tron.TrailBuilder, tron.TrailSegment, tron.OnBike },
    resources = { write = { tron.MatchClock } },
    schedules = { tron.MatchTimeUp },
    run = function(ctx)
        local started = ctx.received(ecsCore.GameStarted)
        if started.count == 0 then return end

        if ctx.resource(tron.MatchClock).phase ~= tron.Phase.waiting then return end

        local at = started.at[1]
        ctx.setResource(tron.MatchClock, 'phase', tron.Phase.racing)
        ctx.setResource(tron.MatchClock, 'endsAt', MATCH_DURATION > 0 and at + MATCH_DURATION or 0)
        local clock = ctx.resource(tron.MatchClock)
        clock.startedAt = at
        clock.nextPickupAt = at + POWERUPS.interval * 1000

        for i = 1, ctx.count do
            local rider = ctx.entities[i]
            setTag(ctx, rider, tron.OnBike, false)
            clearTrail(ctx, rider)
        end

        if MATCH_DURATION > 0 then
            ctx.emitAfter(at + MATCH_DURATION - ctx.now, tron.MatchTimeUp, at + MATCH_DURATION)
        end
    end,
}

---@type EcsSystemSpec
local putRidersOnBikes = {
    name = 'PutRidersOnBikes',
    phase = 'apply',
    after = { 'StartMatch' },
    receives = { ecsCore.PlayerSpawned },
    reads = { tron.Rider },
    writes = { tron.TrailBuilder, tron.TrailSegment, tron.OnBike, tron.Protected, tron.AwaitingRespawn },
    resources = { read = { tron.MatchClock } },
    run = function(ctx)
        local spawned = ctx.received(ecsCore.PlayerSpawned)
        if spawned.count == 0 or not tron.inPlay(ctx.resource(tron.MatchClock).phase) then return end

        local store = ctx.view(tron.Rider)
        for i = 1, spawned.count do
            local rider = spawned.entity[i]
            local slot = rider and store.slot[rider]
            if slot and store.lives[slot] > 0 then
                setTag(ctx, rider, tron.AwaitingRespawn, false)
                setTag(ctx, rider, tron.OnBike, true)
                ctx.add(rider, tron.Protected, { endsAt = (spawned.at[i] --[[@as integer]]) + RESPAWN_GRACE })
                clearTrail(ctx, rider)
            end
        end
    end,
}

---@type EcsSystemSpec
local applyHits = {
    name = 'ApplyHits',
    phase = 'apply',
    after = { 'PutRidersOnBikes' },
    receives = { tron.ZoneLeft, tron.TrailHit },
    reads = { ecsCore.Player },
    writes = { tron.Dying },
    schedules = { tron.DeathTimedOut },
    run = function(ctx)
        local left, hits = ctx.received(tron.ZoneLeft), ctx.received(tron.TrailHit)
        if left.count + hits.count == 0 then return end

        ---@type table<EcsEntity, boolean>
        local handled = {}
        local function hit(rider, owner)
            if not rider or handled[rider] or ctx.has(rider, tron.Dying) then return end
            local player = ctx.read(rider, ecsCore.Player, 'serverId')
            if player == nil then return end

            handled[rider] = true
            ctx.add(rider, tron.Dying)
            if owner and owner ~= player then
                games.creditDeath(player, owner)
            end
            lib.emitClient(player, lib.CLIENT_EVENT.TRON_KILL_RIDER, {})
            ctx.emitAfter(CRASH_TIMEOUT, tron.DeathTimedOut, rider)
        end

        for i = 1, left.count do
            hit(left.rider[i], nil)
        end
        for i = 1, hits.count do
            hit(hits.rider[i], hits.trailOwner[i])
        end
    end,
}

---@type EcsSystemSpec
local loseLives = {
    name = 'LoseLives',
    phase = 'apply',
    after = { 'ApplyHits' },
    receives = { ecsCore.PlayerDied, tron.DeathTimedOut },
    reads = { ecsCore.Player },
    writes = { tron.Rider, tron.TrailBuilder, tron.TrailSegment, tron.OnBike, tron.Dying, tron.Protected, tron.OutOfLives, tron.AwaitingRespawn },
    resources = { read = { tron.MatchClock, ecsCore.Game } },
    emits = { tron.MatchDecided },
    schedules = { tron.RespawnDue },
    run = function(ctx)
        local died, timedOut = ctx.received(ecsCore.PlayerDied), ctx.received(tron.DeathTimedOut)
        if died.count + timedOut.count == 0 then return end

        local clock = ctx.resource(tron.MatchClock)
        local gameId = ctx.resource(ecsCore.Game).id
        local store = ctx.view(tron.Rider)
        ---@type table<EcsEntity, boolean>
        local handled = {}
        local lost = false

        local function loseLife(rider, at)
            local slot = rider and store.slot[rider]
            if not slot or handled[rider] or store.lives[slot] <= 0 or ctx.has(rider, tron.AwaitingRespawn) then return end

            handled[rider] = true
            lost = true
            setTag(ctx, rider, tron.Dying, false)
            setTag(ctx, rider, tron.OnBike, false)
            setTag(ctx, rider, tron.Protected, false)
            ctx.set(rider, tron.Rider, 'lives', store.lives[slot] - 1)
            clearTrail(ctx, rider)

            if store.lives[slot] > 0 then
                ctx.add(rider, tron.AwaitingRespawn)
                ctx.emitAfter(at + RESPAWN_DELAY - ctx.now, tron.RespawnDue, rider)
            else
                ctx.add(rider, tron.OutOfLives)
            end
        end

        for i = 1, died.count do
            if tron.inPlay(clock.phase) then
                if died.at[i] >= clock.startedAt then
                    loseLife(died.entity[i], died.at[i])
                end
            elseif clock.phase == tron.Phase.waiting then
                games.respawn(gameId, died.player[i])
            end
        end
        for i = 1, timedOut.count do
            local rider = timedOut.rider[i]
            if rider and ctx.has(rider, tron.Dying) and not handled[rider] then
                loseLife(rider, ctx.now)
            end
        end

        if lost then
            decideIfOver(ctx)
        end
    end,
}

---@type EcsSystemSpec
local respawnRiders = {
    name = 'RespawnRiders',
    phase = 'apply',
    after = { 'LoseLives' },
    receives = { tron.RespawnDue },
    reads = { tron.Rider, ecsCore.Player },
    resources = { read = { tron.MatchClock, ecsCore.Game } },
    run = function(ctx)
        local due = ctx.received(tron.RespawnDue)
        if due.count == 0 or not tron.inPlay(ctx.resource(tron.MatchClock).phase) then return end

        local gameId = ctx.resource(ecsCore.Game).id
        for i = 1, due.count do
            local rider = due.rider[i]
            local player = rider and ctx.read(rider, ecsCore.Player, 'serverId')
            if player and ctx.has(rider, tron.AwaitingRespawn) and ctx.read(rider, tron.Rider, 'lives') > 0 then
                games.respawn(gameId, player)
            end
        end
    end,
}

---@type EcsSystemSpec
local handleTimeUp = {
    name = 'HandleTimeUp',
    phase = 'apply',
    after = { 'RespawnRiders' },
    receives = { tron.MatchTimeUp },
    query = { with = { tron.Rider, ecsCore.Player } },
    reads = { ecsCore.Player },
    writes = { tron.Rider, tron.TrailBuilder, tron.TrailSegment, tron.OnBike, tron.OutOfLives },
    resources = { write = { tron.MatchClock } },
    emits = { tron.MatchDecided },
    run = function(ctx)
        local timeUp = ctx.received(tron.MatchTimeUp)
        if timeUp.count == 0 then return end

        local clock = ctx.resource(tron.MatchClock)
        if clock.phase ~= tron.Phase.racing then return end

        local store = ctx.view(tron.Rider)
        local players = ctx.view(ecsCore.Player)
        ---@type integer, integer[]
        local best, leaders = 0, {}
        for i = 1, ctx.count do
            local rider = ctx.entities[i]
            local lives = store.lives[store.slot[rider]]
            local player = players.serverId[players.slot[rider]]
            if lives > best then
                best, leaders = lives, { player }
            elseif lives == best and best > 0 then
                leaders[#leaders + 1] = player
            end
        end

        if #leaders <= 1 then
            ctx.emit(tron.MatchDecided, leaders[1] or 0)
            return
        end

        for i = 1, ctx.count do
            local rider = ctx.entities[i]
            local slot = store.slot[rider]
            local player = players.serverId[players.slot[rider]]
            if store.lives[slot] == best then
                ctx.set(rider, tron.Rider, 'lives', 1)
                lib.notify(player, { title = lib.locale('tron.sudden_death_title'), description = lib.locale('tron.sudden_death'), type = 'warning' })
            elseif store.lives[slot] > 0 then
                ctx.set(rider, tron.Rider, 'lives', 0)
                ctx.add(rider, tron.OutOfLives)
                setTag(ctx, rider, tron.OnBike, false)
                clearTrail(ctx, rider)
                lib.emitClient(player, lib.CLIENT_EVENT.TRON_KILL_RIDER, {})
            end
        end

        ctx.setResource(tron.MatchClock, 'phase', tron.Phase.suddenDeath)
        ctx.setResource(tron.MatchClock, 'suddenDeathStartedAt', timeUp.at[1])
    end,
}

---@type EcsSystemSpec
local paintBikes = {
    name = 'PaintBikes',
    phase = 'write',
    receives = { ecsCore.VehicleSpawned },
    reads = { tron.Rider, ecsCore.Player },
    run = function(ctx)
        local spawned = ctx.received(ecsCore.VehicleSpawned)
        for i = 1, spawned.count do
            local rider = spawned.owner[i] ~= 0 and ctx.find(ecsCore.Player, 'serverId', spawned.owner[i])
            local color = rider and ctx.read(rider, tron.Rider, 'color')
            if color then
                local r, g, b = table.unpack(COLORS[color].rgb)
                SetVehicleCustomPrimaryColour(spawned.handle[i], r, g, b)
                SetVehicleCustomSecondaryColour(spawned.handle[i], r, g, b)
            end
        end
    end,
}

---@type EcsSystemSpec
local finishMatch = {
    name = 'FinishMatch',
    phase = 'write',
    after = { 'PaintBikes' },
    receives = { tron.MatchDecided },
    query = { with = { tron.Rider, ecsCore.Player } },
    reads = { tron.Rider, ecsCore.Player },
    resources = { write = { tron.MatchClock }, read = { ecsCore.Game } },
    run = function(ctx)
        local decided = ctx.received(tron.MatchDecided)
        local clock = ctx.resource(tron.MatchClock)
        if decided.count == 0 or not tron.inPlay(clock.phase) then return end

        ctx.setResource(tron.MatchClock, 'phase', tron.Phase.finished)
        local winner = decided.winner[1] ~= 0 and decided.winner[1] or nil
        local store = ctx.view(tron.Rider)
        local players = ctx.view(ecsCore.Player)
        ---@type table<integer, number>
        local scores = {}
        for i = 1, ctx.count do
            local rider = ctx.entities[i]
            local player = players.serverId[players.slot[rider]]
            scores[player] = player == winner and math.huge or store.lives[store.slot[rider]]
        end

        games.endGame(ctx.resource(ecsCore.Game).id, {
            winners = winner and { winner } or nil,
            draw = winner == nil,
            positions = games.positionsFrom(scores),
            notify = function(player)
                if player == winner then
                    return { title = lib.locale('tron.won_title'), description = lib.locale('tron.won'), type = 'success' }
                end
                if winner then
                    return { title = lib.locale('tron.lost_title'), description = lib.locale('tron.lost', GetPlayerName(tostring(winner))), type = 'error' }
                end
                return { title = lib.locale('tron.lost_title'), description = lib.locale('tron.draw'), type = 'info' }
            end,
        })
    end,
}

return {
    detectZoneExits = detectZoneExits,
    systems = { addRiders, removeRiders, startMatch, putRidersOnBikes, applyHits, loseLives, respawnRiders, handleTimeUp, paintBikes, finishMatch },
}
