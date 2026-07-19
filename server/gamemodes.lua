local modes = elib.require('server.gamemodes.modes')
local games = elib.require('server.gamemodes.games')
local config = elib.require('shared.config')

modes.register({
    id = 'ffa',
    label = 'FFA',
    requiredPlayers = 1,
    maxPlayers = 100,
    spawnPoints = config.Safezone.coords,
    events = {
    },
})

local DUEL_ROUNDS = 3
local DUEL_ROUND_DURATION = 2 * 60000

---@type table<integer, table<string, integer>>
local duelWins = {}

modes.register({
    id = 'duel',
    label = '1 vs. 1',
    requiredPlayers = 2,
    locked = true,
    spawnPoints = {
        vector4(963.8, -3110.0, 341.3, 0.0),
        vector4(963.8, -3040.0, 341.3, 180.0),
    },
    loadout = { 'weapon_appistol' },
    rounds = {
        count = DUEL_ROUNDS,
        duration = DUEL_ROUND_DURATION,
    },
    events = {
        gameStarted = function(gameId)
            duelWins[gameId] = {}
        end,

        playerDied = function(gameId, player, killer)
            local wins = duelWins[gameId]

            if wins and killer and killer ~= player then
                wins[killer] = (wins[killer] or 0) + 1
                elib.notify(killer, { title = 'Round Won', description = 'You won the round!', type = 'success' })
                elib.notify(player, { title = 'Round Lost', description = 'You lost the round.', type = 'error' })
            end

            games.endRound(gameId)
        end,

        matchEnded = function(gameId)
            local wins = duelWins[gameId] or {}
            duelWins[gameId] = nil

            local players = games.getPlayers(gameId)
            if players == nil or #players < 2 then
                return
            end

            local playerA, playerB = players[1], players[2]
            local scoreA, scoreB = wins[playerA] or 0, wins[playerB] or 0

            if scoreA == scoreB then
                elib.notify(playerA, { title = 'Duel Over', description = ('Draw, %d - %d.'):format(scoreA, scoreB), type = 'info' })
                elib.notify(playerB, { title = 'Duel Over', description = ('Draw, %d - %d.'):format(scoreB, scoreA), type = 'info' })
            else
                local winner, winnerScore, loser, loserScore = playerA, scoreA, playerB, scoreB
                if scoreB > scoreA then
                    winner, winnerScore, loser, loserScore = playerB, scoreB, playerA, scoreA
                end

                elib.notify(winner, { title = 'Duel Won!', description = ('You won %d - %d!'):format(winnerScore, loserScore), type = 'success' })
                elib.notify(loser, { title = 'Duel Lost', description = ('You lost %d - %d.'):format(loserScore, winnerScore), type = 'error' })
            end

            games.leave(playerA)
            games.leave(playerB)
        end,
    },
})

modes.register({
    id = 'doubles',
    label = '2 vs. 2',
    requiredPlayers = 4,
    locked = true,
    spawnPoints = {
        { vector4(963.8, -3110.0, 341.3, 0.0), vector4(963.8, -3100.0, 341.3, 0.0) },
        { vector4(963.8, -3040.0, 341.3, 180.0), vector4(963.8, -3050.0, 341.3, 180.0) },
    },
    events = {
    },
})

RegisterCommand('join', function(source, args)
    print(('player %s wants to join gamemode %s'):format(source, args[1]))

    if games.getFromPlayer(source) then
        print(('player %s is already in a game'):format(source))
        return
    end

    modes.join(args[1], source)
end, false)

RegisterCommand('leave', function(source)
    print(('player %s wants to leave gamemode'):format(source))

    local gameId = games.getFromPlayer(source)
    if gameId == nil then
        print(('player %s is not in a game'):format(source))
        return
    end

    print(('player %s is leaving game %s'):format(source, gameId))
    games.leave(source)
end, false)

exports('registerGamemode', modes.register)
exports('joinGamemode', modes.join)
exports('leaveGamemode', modes.leave)
