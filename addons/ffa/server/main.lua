local config = require('addons.ffa.config.shared')
local serverConfig = require('addons.ffa.config.server')

---@class FFAOptions
---@field firstPersonOnly boolean?
---@field noCrits boolean?
---@field headshotOnly boolean?

---@param id string
---@param label string
---@param options FFAOptions?
local function registerFFA(id, label, options)
    options = options or {}

    core.gamemode.register({
        id = id,
        label = label,
        requiredPlayers = 1,
        maxPlayers = 100,
        spawnPoints = config.FFA.coords,
        group = 'ffa',
        extensions = { economy = { wallet = 'ffa', rewards = serverConfig.Rewards.ffa } },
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
