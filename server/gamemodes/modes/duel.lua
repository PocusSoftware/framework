local modes = lib.require('server.gamemodes.modes')
local games = lib.require('server.gamemodes.games')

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

        playerLeft = function(gameId)
            duelWins[gameId] = nil

            local players = games.getPlayers(gameId)
            if players == nil then
                return
            end

            for i = 1, #players do
                local remaining = players[i]
                lib.notify(remaining, { title = lib.locale('duel.opponent_left_title'), description = lib.locale('duel.opponent_left'), type = 'error' })
                games.leave(remaining)
            end
        end,

        playerDied = function(gameId, player, killer)
            local wins = duelWins[gameId]

            if wins and killer and killer ~= player then
                wins[killer] = (wins[killer] or 0) + 1
                lib.notify(killer, { title = lib.locale('duel.round_won_title'), description = lib.locale('duel.round_won'), type = 'success' })
                lib.notify(player, { title = lib.locale('duel.round_lost_title'), description = lib.locale('duel.round_lost'), type = 'error' })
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
                lib.notify(playerA, { title = lib.locale('duel.draw_title'), description = lib.locale('duel.draw', scoreA, scoreB), type = 'info' })
                lib.notify(playerB, { title = lib.locale('duel.draw_title'), description = lib.locale('duel.draw', scoreB, scoreA), type = 'info' })
            else
                local winner, winnerScore, loser, loserScore = playerA, scoreA, playerB, scoreB
                if scoreB > scoreA then
                    winner, winnerScore, loser, loserScore = playerB, scoreB, playerA, scoreA
                end

                lib.notify(winner, { title = lib.locale('duel.won_title'), description = lib.locale('duel.won', winnerScore, loserScore), type = 'success' })
                lib.notify(loser, { title = lib.locale('duel.lost_title'), description = lib.locale('duel.lost', loserScore, winnerScore), type = 'error' })
            end

            games.leave(playerA)
            games.leave(playerB)
        end,
    },
})
