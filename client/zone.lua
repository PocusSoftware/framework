local SharedConfig = elib.require('shared.config')
local ClientConfig = elib.require('client.config')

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

local isInSafezone = false

---@param state boolean
local function enablePvP(state)
    SetCanAttackFriendly(elib.cache.ped, state, false)
    NetworkSetFriendlyFireOption(state)
end

---@param state boolean
local function setZoneState(state)
    if isInSafezone == state then return end
    isInSafezone = state

    if state then
        TriggerServerEvent('pocus_framework:server:setBucket', true)
        SetEntityAlpha(elib.cache.ped, 100, false)
        enablePvP(false)
        TriggerEvent('pocus_framework:client:zoneEntered')
    else
        TriggerServerEvent('pocus_framework:server:setBucket', false)
        SetEntityAlpha(elib.cache.ped, 255, false)
        enablePvP(true)
        TriggerEvent('pocus_framework:client:zoneExited')
    end
end

function point:onEnter()
    setZoneState(true)
end

function point:onExit()
    setZoneState(false)
end

function point:nearby()
    marker:draw()
end

CreateThread(function()
    Wait(1000)
    local pedCoords = GetEntityCoords(elib.cache.ped)
    local zoneCoords = SharedConfig.Safezone.coords
    local distance = #(pedCoords - vector3(zoneCoords.x, zoneCoords.y, zoneCoords.z))
    setZoneState(distance <= SharedConfig.Safezone.scale)
end)
