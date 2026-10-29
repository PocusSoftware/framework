local modes = require('server.gamemodes.modes')
local config = require('shared.config')
local serverConfig = require('server.config')

---@class FFAOptions
---@field firstPersonOnly boolean?
---@field noCrits boolean?
---@field headshotOnly boolean?

--- All FFA variants share the ffa wallet, stats group and rewards.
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
        noCrits = options.noCrits,
        headshotOnly = options.headshotOnly,
        firstPerson = options.firstPersonOnly,
    })
end

registerFFA('ffa', 'FFA')
registerFFA('fpsffa', 'First Person FFA', { firstPersonOnly = true })
registerFFA('bodyshot', 'Bodyshot', { noCrits = true })
registerFFA('headshot', 'Headshot Only', { headshotOnly = true })
