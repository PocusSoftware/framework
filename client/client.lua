InZone = false

Citizen.CreateThread(function()
    while true do
        local coords = GetEntityCoords(cache.ped)
        RemoveDecalsInRange(coords.x, coords.y, coords.z, 50.0)
        Wait(2000)
    end
end)
