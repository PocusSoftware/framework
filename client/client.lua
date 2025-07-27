InZone = false
--- gay
Citizen.CreateThread(function()
    while true do
        Wait(2000)
        local coords = GetEntityCoords(PlayerPedId())
        RemoveDecalsInRange(coords.x, coords.y, coords.z, 50.0)
    end
end)
