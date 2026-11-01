local modes = require('core.server.gamemodes.modes')
local games = require('core.server.gamemodes.games')
local config = require('core.shared.config')
local serverConfig = require('core.server.config')

---@class FFAOptions
---@field firstPersonOnly boolean?
---@field noCrits boolean?
---@field headshotOnly boolean?

local SAFEZONE <const> = { coords = config.Safezone.coords, radius = config.Safezone.scale }

--- The safezone around the spawn: players in it are ghosted and can not fight.
---@type GameZoneOptions
local SAFEZONE_EVENTS <const> = {
    onEnter = function(player, entity)
        if player and entity == GetPlayerPed(tostring(player)) then
            lib.emitClient(player, lib.CLIENT_EVENT.ZONE_ENTERED, {})
        end
    end,
    onExit = function(player, entity)
        if player and entity == GetPlayerPed(tostring(player)) then
            lib.emitClient(player, lib.CLIENT_EVENT.ZONE_EXITED, {})
        end
    end,
}

--- All FFA variants share the ffa wallet, stats group, rewards and the spawn safezone.
---@param id string
---@param label string
---@param options FFAOptions?
local function registerFFA(id, label, options)
    options = options or {}

    modes.register({
        id = id,
        label = label,
        requiredPlayers = 1,
        maxPlayers = 100,
        spawnPoints = config.FFA.coords,
        economy = 'ffa',
        group = 'ffa',
        rewards = serverConfig.Rewards.ffa,
        options = { weaponShop = true, quickActions = true, safezone = true },
        noCrits = options.noCrits,
        headshotOnly = options.headshotOnly,
        firstPerson = options.firstPersonOnly,
        events = {
            gameCreated = function(gameId)
                games.addZone(gameId, 'sphere', SAFEZONE, SAFEZONE_EVENTS)
            end,
        },
    })
end

registerFFA('ffa', 'FFA')
registerFFA('fpsffa', 'First Person FFA', { firstPersonOnly = true })
registerFFA('bodyshot', 'Bodyshot', { noCrits = true })
registerFFA('headshot', 'Headshot Only', { headshotOnly = true })
