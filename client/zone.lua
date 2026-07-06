local SharedConfig = elib.require('shared.config')
local ClientConfig = elib.require('client.config')

local point = elib.points.new({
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
    local color = ClientConfig.Safezone.color
    local coords = SharedConfig.Safezone.coords
    local scale = SharedConfig.Safezone.scale
    DrawMarker(ClientConfig.Safezone.markerType, coords.x, coords.y, coords.z, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, scale, scale, scale, color.r, color.g, color.b, color.a, false, false, 2, false, nil, nil,
        false)
end

CreateThread(function()
    Wait(1000)
    local pedCoords = GetEntityCoords(elib.cache.ped)
    local zoneCoords = SharedConfig.Safezone.coords
    local distance = #(pedCoords - vector3(zoneCoords.x, zoneCoords.y, zoneCoords.z))
    setZoneState(distance <= SharedConfig.Safezone.scale)
end)
