local config = require('addons.ffa.shared.config')
local serverConfig = require('addons.ffa.server.config')

---@class FFAOptions
---@field firstPersonOnly boolean?
---@field noCrits boolean?
---@field headshotOnly boolean?

--- All FFA variants share the ffa wallet, stats group, rewards and the spawn safezone.
---@param id string
---@param label string
---@param options FFAOptions?
local function registerFFA(id, label, options)
    options = options or {}

    lib.gamemode.register({
        id = id,
        label = label,
        requiredPlayers = 1,
        maxPlayers = 100,
        spawnPoints = config.FFA.coords,
        economy = 'ffa',
        group = 'ffa',
        rewards = serverConfig.Rewards.ffa,
        options = {
            safezone = { coords = config.Safezone.coords, radius = config.Safezone.scale },
            weaponShop = true,
            quickActions = true,
            radio = true,
            music = 'MP_DM_START_ALL',
        },
        noCrits = options.noCrits,
        headshotOnly = options.headshotOnly,
        firstPerson = options.firstPersonOnly,
    })
end

registerFFA('ffa', lib.locale('ffa.labels.ffa'))
registerFFA('fpsffa', lib.locale('ffa.labels.fpsffa'), { firstPersonOnly = true })
registerFFA('bodyshot', lib.locale('ffa.labels.bodyshot'), { noCrits = true })
registerFFA('headshot', lib.locale('ffa.labels.headshot'), { headshotOnly = true })
