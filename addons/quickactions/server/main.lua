local config = require('addons.quickactions.shared.config')

local QUICK_ACTIONS <const> = config.QuickActions
local COOLDOWN_MS <const> = QUICK_ACTIONS.cooldown * 1000

---@type table<integer, table<string, integer>>
local lastUse = {}

--- Modes turn the actions on with `options.quickActions`.
---@param src integer
---@return boolean
local function inAllowedMode(src)
    local gameId = lib.game.getFromPlayer(src)
    local mode = gameId and lib.game.getMode(gameId)
    return mode ~= nil and mode.options.quickActions == true
end

lib.callback.register(lib.CALLBACK.USE_QUICK_ACTION, function(source, action)
    if action ~= 'health' and action ~= 'armour' then return false end
    if not inAllowedMode(source) then return false end

    local ped = GetPlayerPed(source)
    if ped == 0 or GetEntityHealth(ped) <= 0 then return false end

    local now = GetGameTimer()
    local uses = lastUse[source]
    if uses == nil then
        uses = {}
        lastUse[source] = uses
    end
    if uses[action] and now - uses[action] < COOLDOWN_MS then return false end
    uses[action] = now

    if action == 'health' then
        SetEntityHealth(ped, GetEntityMaxHealth(ped))
    else
        SetPedArmour(ped, QUICK_ACTIONS.armour)
    end
    return true
end)

AddEventHandler('playerDropped', function()
    lastUse[source] = nil
end)
