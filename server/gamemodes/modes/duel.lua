local modes = elib.require('server.gamemodes.modes')
local games = elib.require('server.gamemodes.games')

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
        vector4(942.6111, -3075.3169, 341.2969, 308.1449),
        vector4(942.6111, -3075.3169, 341.2969, 308.1449),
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

        playerLeft = function(gameId, player)
            duelWins[gameId] = nil

            local players = games.getPlayers(gameId)
            if players == nil then
                return
            end

            for i = 1, #players do
                local remaining = players[i]
                elib.notify(remaining, { title = 'Duel Ended', description = 'Your opponent left the match.', type = 'error' })
                games.leave(remaining)
            end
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
