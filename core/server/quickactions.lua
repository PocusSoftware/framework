local serverConfig = require('core.server.config')
local games = require('core.server.gamemodes.games')

local QUICK_ACTIONS <const> = serverConfig.QuickActions
local COOLDOWN_MS <const> = QUICK_ACTIONS.cooldown * 1000

---@type table<integer, table<string, integer>>
local lastUse = {}

---@param src integer
---@return boolean
local function inAllowedGroup(src)
    local gameId = games.getFromPlayer(src)
    local group = gameId and games.getMode(gameId)?.group
    return group ~= nil and QUICK_ACTIONS.groups[group] == true
end

lib.callback.register(lib.CALLBACK.USE_QUICK_ACTION, function(source, action)
    if action ~= 'health' and action ~= 'armour' then return false end
    if not inAllowedGroup(source) then return false end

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
