local SharedConfig = elib.require('shared.config')
local ClientConfig = elib.require('client.config')

---@param state boolean
local function enablePvP(state)
    SetCanAttackFriendly(elib.cache.ped, state, false)
    NetworkSetFriendlyFireOption(state)
end

RegisterNetEvent('pocus_framework:client:zoneEntered', function()
    SetEntityAlpha(elib.cache.ped, 100, false)
    enablePvP(false)
end)

RegisterNetEvent('pocus_framework:client:zoneExited', function()
    SetEntityAlpha(elib.cache.ped, 255, false)
    enablePvP(true)
end)

local safezoneCheckpoint = nil

CreateThread(function()
    local coords = SharedConfig.Safezone.coords
    local scale = SharedConfig.Safezone.scale
    local color = ClientConfig.Safezone.color
    local checkpointType = ClientConfig.Safezone.checkpointType

    safezoneCheckpoint = CreateCheckpoint(checkpointType, coords.x, coords.y, coords.z, coords.x, coords.y, coords.z, scale, color.r, color.g, color.b, color.a, 0)
end)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= elib.cache.resource then return end

    if safezoneCheckpoint then
        DeleteCheckpoint(safezoneCheckpoint)
    end
end)
