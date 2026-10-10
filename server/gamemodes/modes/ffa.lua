local modes = require('server.gamemodes.modes')
local config = require('shared.config')

local FIRST_PERSON_EVENTS <const> = {
    playerJoined = function(_, player)
        TriggerClientEvent('pocus_framework:client:firstPersonLocked', player)
    end,

    playerLeft = function(_, player)
        TriggerClientEvent('pocus_framework:client:firstPersonUnlocked', player)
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
        events = firstPersonOnly and FIRST_PERSON_EVENTS or {},
    })
end

registerFFA('ffa', 'FFA')
registerFFA('fpsffa', 'First Person FFA', true)
