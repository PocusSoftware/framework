local config = require('addons.quickactions.config.shared')

local QUICK_ACTIONS <const> = config.QuickActions
local COOLDOWN_MS <const> = QUICK_ACTIONS.cooldown * 1000

local cooldown = lib.cooldown(COOLDOWN_MS)

---@param src integer
---@return boolean
local function inAllowedMode(src)
    local gameId = core.game.getFromPlayer(src)
    local mode = gameId and core.game.getMode(gameId)
    return mode ~= nil and mode.options.quickActions == true
end

lib.callback.register(lib.CALLBACK.USE_QUICK_ACTION, function(source, action)
    if action ~= 'health' and action ~= 'armour' then return false end
    if not inAllowedMode(source) then return false end

    local ped = GetPlayerPed(source)
    if ped == 0 or GetEntityHealth(ped) <= 0 then return false end

    return cooldown:use(source, action)
end)

lib.hook.on('player:dropped', function(src)
    cooldown:clear(src)
end)
