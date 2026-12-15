local modes = core.gamemode
local games = core.game
local config = require('addons.gungame.config.shared')
local serverConfig = require('addons.gungame.config.server')

local WEAPONS <const> = config.GunGame.weapons
local MAX_LEVEL <const> = #WEAPONS

---@type table<integer, integer>
local WEAPON_HASHES <const> = {}
for i = 1, MAX_LEVEL do
    WEAPON_HASHES[i] = joaat(WEAPONS[i].hash) & 0xFFFFFFFF
end

---@type table<integer, table<integer, integer>>
local playerLevels = {}

modes.register({
    id = 'gungame',
    options = { radioAnimation = false },
    label = lib.locale('gungame.label'),
    requiredPlayers = 1,
    maxPlayers = 16,
    spawnPoints = config.GunGame.coords,
    loadout = function(gameId, player)
        local level = playerLevels[gameId]?[player] or 1
        return { WEAPONS[level].hash }
    end,
    extensions = { economy = { rewards = serverConfig.Rewards.gungame } },
    onDeath = 'none',
    scoreboard = function(gameId, player)
        local level = playerLevels[gameId]?[player]
        if level == nil then return nil end
        return { text = lib.locale('gungame.scoreboard', level, MAX_LEVEL) }
    end,
    events = {
        gameCreated = function(gameId)
            playerLevels[gameId] = {}
        end,

        gameEnded = function(gameId)
            playerLevels[gameId] = nil
        end,

        playerJoined = function(gameId, player)
            local levels = playerLevels[gameId]
            if levels then
                levels[player] = 1
            end
        end,

        playerLeft = function(gameId, player)
            local levels = playerLevels[gameId]
            if levels then
                levels[player] = nil
            end
        end,

        ---@param weapon number? the hash of the weapon that dealt the fatal blow, corroborated server-side
        playerDied = function(gameId, victim, killer, weapon)
            local levels = playerLevels[gameId]
            if levels == nil then
                return
            end

            if killer and killer ~= victim then
                local killerLevel = levels[killer] or 1

                if weapon == WEAPON_HASHES[killerLevel] then
                    local level = killerLevel + 1

                    if level > MAX_LEVEL then
                        local scores = table.clone(levels)
                        scores[killer] = level
                        games.endGame(gameId, {
                            winners = { killer },
                            positions = games.positionsFrom(scores),
                            notify = function(player)
                                if player == killer then
                                    return { title = lib.locale('gungame.won_title'), description = lib.locale('gungame.won'), type = 'success' }
                                end
                                return { title = lib.locale('gungame.match_ended_title'), description = lib.locale('gungame.match_ended'), type = 'info' }
                            end,
                        })
                        return
                    end

                    levels[killer] = level
                    games.setLoadout(killer, { WEAPONS[level].hash })
                    lib.emitClient(killer, lib.CLIENT_EVENT.GUNGAME_ADVANCED, {})
                    lib.notify(killer, { title = lib.locale('gungame.weapon_upgraded_title'), description = lib.locale('gungame.weapon_upgraded', WEAPONS[level].label), type = 'success' })
                end
            end

            games.respawn(gameId, victim)
        end,
    },
})
