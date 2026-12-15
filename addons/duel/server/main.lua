local modes = core.gamemode
local games = core.game
local config = require('addons.duel.config.shared')
local serverConfig = require('addons.duel.config.server')

---@type table<integer, table<integer, integer>>
local duelWins = {}

modes.register({
    id = 'duel',
    options = { radioAnimation = false },
    label = lib.locale('duel.label'),
    requiredPlayers = 2,
    joinPolicy = 'closed',
    spawnPoints = config.Arena,
    loadout = { 'weapon_appistol' },
    extensions = { economy = { rewards = serverConfig.Rewards.duel } },
    rounds = {
        count = serverConfig.Duel.rounds,
        duration = serverConfig.Duel.roundDuration * 1000,
    },
    scoreboard = function(gameId, player)
        local wins = duelWins[gameId]
        return { text = lib.locale('duel.round_wins', wins and wins[player] or 0) }
    end,
    events = {
        gameCreated = function(gameId)
            duelWins[gameId] = {}
        end,

        gameEnded = function(gameId)
            duelWins[gameId] = nil
        end,

        playerLeft = function(gameId)
            games.endGame(gameId, {
                notify = { title = lib.locale('duel.opponent_left_title'), description = lib.locale('duel.opponent_left'), type = 'error' },
            })
        end,

        playerDied = function(gameId, player, killer)
            local wins = duelWins[gameId]

            if wins and killer and killer ~= player then
                wins[killer] = (wins[killer] or 0) + 1
                lib.notify(killer, { title = lib.locale('duel.round_won_title'), description = lib.locale('duel.round_won'), type = 'success' })
                lib.notify(player, { title = lib.locale('duel.round_lost_title'), description = lib.locale('duel.round_lost'), type = 'error' })
            end
        end,

        matchEnded = function(gameId)
            local wins = duelWins[gameId] or {}

            local players = games.getPlayers(gameId)
            if players == nil or #players < 2 then
                return
            end

            local playerA, playerB = players[1], players[2]
            local scoreA, scoreB = wins[playerA] or 0, wins[playerB] or 0

            if scoreA == scoreB then
                games.endGame(gameId, {
                    draw = true,
                    notify = function(player)
                        local own, other = scoreA, scoreB
                        if player == playerB then own, other = scoreB, scoreA end
                        return { title = lib.locale('duel.draw_title'), description = lib.locale('duel.draw', own, other), type = 'info' }
                    end,
                })
                return
            end

            local winner, winnerScore, loserScore = playerA, scoreA, scoreB
            if scoreB > scoreA then
                winner, winnerScore, loserScore = playerB, scoreB, scoreA
            end

            games.endGame(gameId, {
                winners = { winner },
                notify = function(player)
                    if player == winner then
                        return { title = lib.locale('duel.won_title'), description = lib.locale('duel.won', winnerScore, loserScore), type = 'success' }
                    end
                    return { title = lib.locale('duel.lost_title'), description = lib.locale('duel.lost', loserScore, winnerScore), type = 'error' }
                end,
            })
        end,
    },
})
