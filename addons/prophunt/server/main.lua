local modes = core.gamemode
local games = core.game
local config = require('addons.prophunt.config.shared')
local serverConfig = require('addons.prophunt.config.server')
local game = require('addons.prophunt.server.game')
require('addons.prophunt.server.events')

local PROPHUNT <const> = config.Prophunt
local SETTINGS <const> = serverConfig.Prophunt
local ROUNDS <const> = SETTINGS.rounds
local HIDE_TIME <const> = SETTINGS.hideTime * 1000
local SEEK_TIME <const> = SETTINGS.seekTime * 1000
local RESPAWN_DELAY <const> = SETTINGS.respawnDelay * 1000

local prophuntGames = game.games

modes.register({
    id = 'prophunt',
    label = lib.locale('prophunt.label'),
    requiredPlayers = 2,
    maxPlayers = 12,
    joinPolicy = 'lobby',
    lobby = true,
    onDeath = 'none',
    hud = false,
    noWeaponDamage = true,
    group = 'prophunt',
    rewards = serverConfig.Rewards.prophunt,
    options = { overheadIds = false, music = 'KILL_LIST_START_MUSIC' },
    rounds = { count = ROUNDS, duration = SEEK_TIME > 0 and HIDE_TIME + SEEK_TIME or 0 },
    teams = {
        { id = 'hunters', label = lib.locale('prophunt.teams.hunters'), hudColour = PROPHUNT.teams.hunters.hudColour, spawnPoints = { PROPHUNT.hunterSpawn } },
        { id = 'props', label = lib.locale('prophunt.teams.props'), hudColour = PROPHUNT.teams.props.hudColour, spawnPoints = { PROPHUNT.propSpawn } },
    },
    loadout = function(_, player)
        return game.sideOf(player) == 'hunters' and PROPHUNT.hunterLoadout or nil
    end,
    spawnOptions = function(gameId, player)
        if game.sideOf(player) ~= 'props' then
            return nil
        end
        if prophuntGames[gameId]?.found[player] then
            return { invincible = true }
        end
        return { health = PROPHUNT.propHealth }
    end,
    scoreboard = function(gameId, player)
        local wins = prophuntGames[gameId]?.wins[player]
        if wins == nil then return nil end
        local team = PROPHUNT.teams[game.sideOf(player) or 'props']
        return { text = lib.locale('prophunt.hud_wins', wins), colour = team.hudColour }
    end,
    events = {
        gameCreated = function(gameId)
            prophuntGames[gameId] = {
                round = 0,
                hiding = false,
                hideStartedAt = 0,
                allFound = false,
                found = {},
                disguises = {},
                picked = {},
                placedAt = {},
                shot = {},
                taunted = {},
                tauntSounds = {},
                wins = {},
            }
        end,

        gameEnded = function(gameId)
            prophuntGames[gameId] = nil
        end,

        playerJoined = function(gameId, player)
            prophuntGames[gameId].wins[player] = 0
            game.broadcastState(gameId)
        end,

        playerLeft = function(gameId, player)
            local prophunt = prophuntGames[gameId]
            if prophunt == nil then
                return
            end

            prophunt.disguises[player] = nil
            prophunt.wins[player] = nil
            prophunt.found[player] = nil
            lib.emitClient(player, lib.CLIENT_EVENT.PROPHUNT_STATE, {})

            local hunters = games.getTeamPlayers(gameId, 'hunters') or {}
            local props = games.getTeamPlayers(gameId, 'props') or {}
            if prophunt.round > 0 and (#hunters == 0 or #props == 0) then
                games.endGame(gameId, {
                    notify = { title = lib.locale('prophunt.match_ended_title'), description = lib.locale('prophunt.match_ended'), type = 'error' },
                })
                return
            end

            game.broadcastState(gameId)
            game.checkAllFound(gameId)
        end,

        roundStarted = function(gameId, round)
            local prophunt = prophuntGames[gameId]
            local now = GetGameTimer()
            prophunt.round = round
            prophunt.hiding = true
            prophunt.allFound = false
            prophunt.hideEndsAt = now + HIDE_TIME
            prophunt.endsAt = SEEK_TIME > 0 and now + HIDE_TIME + SEEK_TIME or nil
            game.broadcastState(gameId)

            SetTimeout(HIDE_TIME, function()
                if prophuntGames[gameId] == prophunt and prophunt.round == round then
                    prophunt.hiding = false
                    prophunt.hideStartedAt = GetGameTimer()
                    table.wipe(prophunt.taunted)
                    game.broadcastState(gameId)
                    game.autoTaunt(gameId, prophunt, round)
                end
            end)
        end,

        roundEnded = function(gameId)
            local prophunt = prophuntGames[gameId]
            local winners = prophunt.allFound and 'hunters' or 'props'
            for _, player in ipairs(games.getTeamPlayers(gameId, winners) or {}) do
                prophunt.wins[player] = (prophunt.wins[player] or 0) + 1
            end

            game.removeDisguises(prophunt)
            table.wipe(prophunt.found)
            prophunt.hiding, prophunt.hideEndsAt, prophunt.endsAt = false, nil, nil

            if prophunt.round < ROUNDS then
                local players = games.getPlayers(gameId) or {}
                for i = 1, #players do
                    local player = players[i]
                    games.setTeam(player, game.sideOf(player) == 'hunters' and 'props' or 'hunters')
                end
            end
            game.broadcastState(gameId)
        end,

        matchEnded = function(gameId)
            game.finish(gameId)
        end,

        playerDied = function(gameId, player)
            local prophunt = prophuntGames[gameId]
            if prophunt == nil then
                return
            end

            if prophunt.round > 0 and game.sideOf(player) == 'props' and not prophunt.found[player] then
                prophunt.found[player] = true
                prophunt.disguises[player] = nil
                game.broadcastState(gameId)
                game.checkAllFound(gameId)
            end

            local round = prophunt.round
            SetTimeout(RESPAWN_DELAY, function()
                if prophuntGames[gameId] == prophunt and prophunt.round == round then
                    games.respawn(gameId, player)
                end
            end)
        end,
    },
})
