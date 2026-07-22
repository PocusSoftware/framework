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

CreateThread(function()
    local coords = SharedConfig.Safezone.coords
    local scale = SharedConfig.Safezone.scale
    local color = ClientConfig.Safezone.color
    local markerType = ClientConfig.Safezone.markerType

    while true do
        local distance = #(GetEntityCoords(elib.cache.ped) - coords.xyz)

        if distance <= scale then
            DrawMarker(markerType, coords.x, coords.y, coords.z, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, scale, scale, scale, color.r, color.g, color.b, color.a, false, false, 2, false, nil, nil,
                false)
            Wait(0)
        else
            Wait(1000)
        end
    end
end)
