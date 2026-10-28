local modes = require('server.gamemodes.modes')
local config = require('shared.config')
local serverConfig = require('server.config')

local FIRST_PERSON_EVENTS <const> = {
    playerJoined = function(_, player)
        lib.emitClient(player, lib.CLIENT_EVENT.FIRST_PERSON_LOCKED, {})
    end,

    playerLeft = function(_, player)
        lib.emitClient(player, lib.CLIENT_EVENT.FIRST_PERSON_UNLOCKED, {})
    end,
}

---@param id string
---@param label string
---@param firstPersonOnly boolean?
local function registerFFA(id, label, firstPersonOnly)
    modes.register({
        id = id,
        label = label,
        requiredPlayers = 1,
        maxPlayers = 100,
        spawnPoints = config.FFA.coords,
        economy = 'ffa',
        group = 'ffa',
        rewards = serverConfig.Rewards.ffa,
        events = firstPersonOnly and FIRST_PERSON_EVENTS or {},
    })
end

registerFFA('ffa', 'FFA')
registerFFA('fpsffa', 'First Person FFA', true)
