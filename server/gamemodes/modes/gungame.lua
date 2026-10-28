local modes = require('server.gamemodes.modes')
local games = require('server.gamemodes.games')
local config = require('shared.config')
local serverConfig = require('server.config')

local WEAPONS <const> = config.GunGame.weapons
local MAX_LEVEL <const> = #WEAPONS

---@type table<integer, integer>
local WEAPON_HASHES <const> = {}
for i = 1, MAX_LEVEL do
    WEAPON_HASHES[i] = joaat(WEAPONS[i].hash) & 0xFFFFFFFF
end

---@type table<integer, table<string, integer>>
local playerLevels = {}

---@param gameId integer
---@param winner string
---@param players string[]
local function endMatch(gameId, winner, players)
    playerLevels[gameId] = nil

    local matchPlayers = {}
    for i = 1, #players do
        matchPlayers[i] = players[i]
    end

    for i = 1, #matchPlayers do
        local remaining = matchPlayers[i]
        if remaining == winner then
            lib.notify(remaining, { title = lib.locale('gungame.won_title'), description = lib.locale('gungame.won'), type = 'success' })
        else
            lib.notify(remaining, { title = lib.locale('gungame.match_ended_title'), description = lib.locale('gungame.match_ended'), type = 'info' })
        end
        games.leave(remaining)
    end
end

modes.register({
    id = 'gungame',
    label = 'Gun Game',
    requiredPlayers = 1,
    maxPlayers = 16,
    spawnPoints = config.GunGame.coords,
    loadout = { WEAPONS[1].hash },
    rewards = serverConfig.Rewards.gungame,
    events = {
        gameStarted = function(gameId)
            playerLevels[gameId] = {}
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
                        local players = games.getPlayers(gameId)
                        if players then
                            endMatch(gameId, killer, players)
                        end
                        return
                    end

                    levels[killer] = level
                    lib.emitClient(killer, lib.CLIENT_EVENT.GUN_GAME_WEAPON_UPGRADED, { weaponHash = WEAPONS[level].hash })
                    lib.notify(killer, { title = lib.locale('gungame.weapon_upgraded_title'), description = lib.locale('gungame.weapon_upgraded', WEAPONS[level].label), type = 'success' })
                end
            end

            local victimLevel = levels[victim] or 1
            games.respawn(gameId, victim, { WEAPONS[victimLevel].hash })
        end,
    },
})
