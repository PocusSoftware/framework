local Config = lib.require('shared.config')

local marker = lib.marker.new({
    coords = Config.Safezone.coords,
    type = Config.Safezone.markerType,
    color = Config.Safezone.color,
    width = Config.Safezone.scale,
    height = Config.Safezone.scale,
})

local point = lib.points.new({
    coords = Config.Safezone.coords,
    distance = Config.Safezone.scale,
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

local blip = AddBlipForCoord(Config.Safezone.coords.x, Config.Safezone.coords.y,
    Config.Safezone.coords.z)
SetBlipSprite(blip, Config.Safezone.blipSprite)
SetBlipDisplay(blip, Config.Safezone.blipDisplay)
SetBlipScale(blip, Config.Safezone.blipScale)
SetBlipColour(blip, Config.Safezone.blipColor)
SetBlipAsShortRange(blip, Config.Safezone.blipShortRange)

BeginTextCommandSetBlipName('STRING')
AddTextComponentString(Config.Safezone.blipName)
EndTextCommandSetBlipName(blip)
