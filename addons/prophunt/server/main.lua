local modes = core.gamemode
local config = require('addons.prophunt.config.shared')
local serverConfig = require('addons.prophunt.config.server')
local prophunt = require('addons.prophunt.shared.components')
local roster = require('addons.prophunt.server.roster')
local taunts = require('addons.prophunt.server.taunts')
local hunting = require('addons.prophunt.server.hunting')
local rounds = require('addons.prophunt.server.rounds')

local games = core.game
local ecsCore = lib.ecs.core

local PROPHUNT <const> = config.Prophunt
local SETTINGS <const> = serverConfig.Prophunt
local ROUNDS <const> = SETTINGS.rounds
local HIDE_TIME <const> = SETTINGS.hideTime * 1000
local SEEK_TIME <const> = SETTINGS.seekTime * 1000
local MODE <const> = 'prophunt'

lib.ecs.mode(MODE, function(mode)
    mode:tickInterval(SETTINGS.tickInterval)

    mode:system(roster.changeDisguises)
    mode:system(roster.placeDisguises)
    mode:system(taunts.acceptTaunts)
    mode:system(taunts.dropDecoys)
    mode:system(taunts.tauntAutomatically)
    mode:system(hunting.validateShots)

    mode:system(roster.addPlayers)
    mode:system(rounds.endRound)
    mode:system(rounds.startRound)
    mode:system(roster.assignDisguises)
    mode:system(rounds.releaseHunters)
    mode:system(hunting.markFoundProps)
    mode:system(hunting.checkAllFound)
    mode:system(hunting.applyShots)
    mode:system(taunts.announceTaunts)
    mode:system(rounds.endRoundWhenDue)
    mode:system(rounds.concludeRound)
    mode:system(rounds.finishMatch)
    mode:system(rounds.scheduleRespawns)
    mode:system(rounds.respawnPlayers)
    mode:system(rounds.endAbandonedMatch)
end)

---@param src integer
---@return EcsPublicWorld? world
---@return EcsEntity? player
local function requestOf(src)
    local world = lib.ecs.worldOf(src)
    if world == nil or world.mode ~= MODE then return nil, nil end
    return world, world:find(ecsCore.Player, 'serverId', src)
end

lib.onServer(lib.SERVER_EVENT.PROPHUNT_PROP_PICKED, function(src, payload)
    local world, player = requestOf(src)
    if world and player then
        world:emit(prophunt.PropPickRequested, player, payload.index, payload.variation)
    end
end)

lib.onServer(lib.SERVER_EVENT.PROPHUNT_PLACED, function(src, payload)
    local world, player = requestOf(src)
    if world and player then
        world:emit(prophunt.PropPlacementRequested, player, payload.placed, payload.heading)
    end
end)

lib.onServer(lib.SERVER_EVENT.PROPHUNT_TAUNT, function(src, payload)
    local world, player = requestOf(src)
    if world and player then
        world:emit(prophunt.TauntRequested, player, payload.sound, payload.round)
    end
end)

lib.onServer(lib.SERVER_EVENT.PROPHUNT_DECOY, function(src, payload)
    local world, player = requestOf(src)
    if world and player then
        world:emit(prophunt.DecoyRequested, player, payload.sound, payload.round)
    end
end)

lib.onServer(lib.SERVER_EVENT.PROPHUNT_SHOT, function(src, payload)
    local world, player = requestOf(src)
    if world and player then
        world:emit(prophunt.ShotRequested, player, payload.target)
    end
end)

AddEventHandler('weaponDamageEvent', function(attacker)
    local world = lib.ecs.worldOf(attacker)
    if world and world.mode == MODE then
        CancelEvent()
    end
end)

modes.register({
    id = MODE,
    label = lib.locale('prophunt.label'),
    requiredPlayers = 2,
    maxPlayers = 12,
    joinPolicy = 'lobby',
    lobby = true,
    events = { gameStarted = rounds.checkTeams },
    onDeath = 'none',
    hud = false,
    noWeaponDamage = true,
    group = 'prophunt',
    extensions = { economy = { rewards = serverConfig.Rewards.prophunt } },
    options = { music = false, playerNames = false, radioAnimation = false },
    rounds = { count = ROUNDS, duration = SEEK_TIME > 0 and HIDE_TIME + SEEK_TIME or 0 },
    teams = {
        { id = 'hunters', label = lib.locale('prophunt.teams.hunters'), hudColour = PROPHUNT.teams.hunters.hudColour, spawnPoints = { PROPHUNT.hunterSpawn } },
        { id = 'props', label = lib.locale('prophunt.teams.props'), hudColour = PROPHUNT.teams.props.hudColour, spawnPoints = { PROPHUNT.propSpawn } },
    },
    loadout = function(_, player)
        return games.getTeam(player) == 'hunters' and PROPHUNT.hunterLoadout or nil
    end,
    spawnOptions = function(_, player)
        if games.getTeam(player) ~= 'props' then
            return nil
        end

        local world = lib.ecs.worldOf(player)
        if world then
            local entity = world:find(ecsCore.Player, 'serverId', player)
            if entity and world:has(entity, prophunt.Found) then
                return { invincible = true }
            end
        end
        return { health = PROPHUNT.propHealth }
    end,
    scoreboard = function(_, player)
        local world = lib.ecs.worldOf(player)
        if not world then return nil end
        local entity = world:find(ecsCore.Player, 'serverId', player)
        if entity == nil or not world:has(entity, prophunt.Score) then return nil end

        local team = PROPHUNT.teams[games.getTeam(player) or 'props']
        return { text = lib.locale('prophunt.hud_wins', world:read(entity, prophunt.Score, 'wins')), colour = team.hudColour }
    end,
})
