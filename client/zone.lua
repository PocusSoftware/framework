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

local function disablePvP(state)
    if not state then return end
    while true do
        Wait(0)
        DisablePlayerFiring(cache.ped, state)
    end
end

function point:onEnter()
    TriggerServerEvent('enty:setBucket', true)
    SetEntityAlpha(cache.ped, 100, false)
    disablePvP(true)
end

function point:onExit()
    SetEntityAlpha(cache.ped, 255, false)
    TriggerServerEvent('enty:setBucket', false)
    disablePvP(false)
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
