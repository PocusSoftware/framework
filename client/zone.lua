local SharedConfig = lib.require('shared.config')
local ClientConfig = lib.require('client.config')

local marker = lib.marker.new({
    coords = SharedConfig.Safezone.coords,
    type = ClientConfig.Safezone.markerType,
    color = ClientConfig.Safezone.color,
    width = SharedConfig.Safezone.scale,
    height = SharedConfig.Safezone.scale,
})

local point = lib.points.new({
    coords = SharedConfig.Safezone.coords,
    distance = SharedConfig.Safezone.scale,
})

local function enablePvP(state)
    SetCanAttackFriendly(cache.ped, state, false)
    NetworkSetFriendlyFireOption(state)
end

function point:onEnter()
    TriggerServerEvent('enty_framework:server:setBucket', true)
    SetEntityAlpha(cache.ped, 100, false)
    enablePvP(false)
    TriggerEvent('enty_framework:client:zoneEntered')
end

function point:onExit()
    TriggerServerEvent('enty_framework:server:setBucket', false)
    SetEntityAlpha(cache.ped, 255, false)
    enablePvP(true)
    TriggerEvent('enty_framework:client:zoneExited')
end

function point:nearby()
    marker:draw()
end

local blip = AddBlipForCoord(SharedConfig.Safezone.coords.x, SharedConfig.Safezone.coords.y,
    SharedConfig.Safezone.coords.z)
SetBlipSprite(blip, ClientConfig.Safezone.blipSprite)
SetBlipDisplay(blip, ClientConfig.Safezone.blipDisplay)
SetBlipScale(blip, ClientConfig.Safezone.blipScale)
SetBlipColour(blip, ClientConfig.Safezone.blipColor)
SetBlipAsShortRange(blip, ClientConfig.Safezone.blipShortRange)

BeginTextCommandSetBlipName('STRING')
AddTextComponentString(ClientConfig.Safezone.blipName)
EndTextCommandSetBlipName(blip)
