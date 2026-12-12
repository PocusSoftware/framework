local store = require('core.server.gamemodes.games.state')
local spawning = require('core.server.gamemodes.games.spawning')
local lifecycle = require('core.server.gamemodes.games.lifecycle')
local gameEcs = require('core.server.gamemodes.ecs')

local games, playerToGame, toPlayer, pay, syncState in store
local spawnPlayer in spawning
local endRound, endGame in lifecycle

---@param game Game
---@param teamId string
---@return integer
local function bestOtherScore(game, teamId)
    local best = 0
    for id, team in pairs(game.teams or {}) do
        if id ~= teamId and team.score > best then
            best = team.score
        end
    end
    return best
end

---@param game Game
---@param teamId string
---@param amount integer
local function scoreTeam(game, teamId, amount)
    local team = game.teams and game.teams[teamId]
    if team == nil or game.state ~= 'running' then
        return
    end

    team.score += amount
    syncState(game)
    game.mode.events.teamScored(game.id, teamId, team.score)

    local scoreLimit = game.mode.scoreLimit
    if scoreLimit == nil or team.score < scoreLimit or games[game.id] ~= game then
        return
    end

    local winnerScore, loserScore = team.score, bestOtherScore(game, teamId)
    local winners = table.move(team.players, 1, #team.players, 1, {})

    endGame(game.id, {
        winners = winners,
        notify = function(player)
            if game.playerTeam[player] == teamId then
                return { title = lib.locale('gamemodes.team_won_title'), description = lib.locale('gamemodes.team_won', winnerScore, loserScore), type = 'success' }
            end
            return { title = lib.locale('gamemodes.team_lost_title'), description = lib.locale('gamemodes.team_lost', team.label, winnerScore, loserScore), type = 'error' }
        end,
    })
end

---@param game Game
---@param victim integer
---@param killer integer?
---@param weapon number?
local function handleDeath(game, victim, killer, weapon)
    local mode = game.mode
    local killerTeam = killer and game.playerTeam[killer]
    local enemyKill = killer ~= nil and killer ~= victim and (killerTeam == nil or killerTeam ~= game.playerTeam[victim])

    lib.hook.emit('game:death', game.id, mode, victim, enemyKill and killer or nil)
    game.deaths[victim] = (game.deaths[victim] or 0) + 1
    if killer ~= nil and enemyKill then
        game.kills[killer] = (game.kills[killer] or 0) + 1
        pay(game, killer, 'kill')
        lib.emitClient(killer, lib.CLIENT_EVENT.KILL_CONFIRMED, { victim = GetPlayerName(tostring(victim)) or tostring(victim) })
    end

    mode.events.playerDied(game.id, victim, killer, weapon)
    gameEcs.emitForPlayer(game, victim, lib.ecs.core.PlayerDied, killer or 0, weapon or 0, GetGameTimer())

    if games[game.id] ~= game or game.state == 'ended' or playerToGame[victim] ~= game then
        return
    end

    if enemyKill and killerTeam ~= nil then
        scoreTeam(game, killerTeam, 1)
        if games[game.id] ~= game or game.state == 'ended' then
            return
        end
    end

    local onDeath = mode.onDeath
    if onDeath == 'none' then
        return
    end

    if onDeath == 'respawn' or game.state == 'lobby' then
        spawnPlayer(game, victim)
    elseif onDeath == 'endRound' then
        endRound(game.id)
    end
end

local DEATH_RESOLVE_DELAY <const> = 300

---@param id integer
local function resolveDeath(id)
    local game = games[id]
    local pending = game?.pendingDeath
    if game == nil or pending == nil then
        return
    end

    game.pendingDeath = nil
    game.deathHandledForRound = pending.round

    handleDeath(game, pending.victim, pending.killer, pending.weapon)
end

---@param victim unknown
---@param killer unknown
---@param weapon number?
local function reportDeath(victim, killer, weapon)
    victim = toPlayer(victim)
    killer = killer and toPlayer(killer) or nil

    local game = playerToGame[victim]
    if game == nil or game.state == 'ended' then
        return
    end

    local credited = game.deathCredit[victim]
    if credited ~= nil then
        game.deathCredit[victim] = nil
        if killer == nil and playerToGame[credited] == game then
            killer = credited
        end
    end

    if game.round == nil or game.mode.onDeath ~= 'endRound' then
        handleDeath(game, victim, killer, weapon)
        return
    end

    if game.deathHandledForRound == game.round then
        return
    end

    local pending = game.pendingDeath
    if pending ~= nil and pending.round == game.round then
        -- The first victim decides the round. Only enrich that same death.
        if victim == pending.victim and killer ~= nil then
            pending.killer = killer
            pending.weapon = weapon
        end
        return
    end

    game.pendingDeath = { round = game.round, victim = victim, killer = killer, weapon = weapon }

    SetTimeout(DEATH_RESOLVE_DELAY, function()
        resolveDeath(game.id)
    end)
end

---@param id integer
---@param teamId string
---@param amount integer
local function addTeamScore(id, teamId, amount)
    local game = games[id]
    if game ~= nil then
        scoreTeam(game, teamId, amount)
    end
end

---@param player unknown
---@return integer? kills, integer? deaths
local function getStats(player)
    player = toPlayer(player)
    local game = playerToGame[player]
    if game == nil then
        return nil, nil
    end
    return game.kills[player] or 0, game.deaths[player] or 0
end

---@param victim unknown
---@param killer unknown
local function creditDeath(victim, killer)
    victim = toPlayer(victim)
    local game = playerToGame[victim]
    if game ~= nil then
        game.deathCredit[victim] = toPlayer(killer)
    end
end

return {
    scoreTeam = scoreTeam,
    addTeamScore = addTeamScore,
    reportDeath = reportDeath,
    getStats = getStats,
    creditDeath = creditDeath,
}
