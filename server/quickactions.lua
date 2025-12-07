RegisterNetEvent('enty_framework:server:setHealth', function()
    local src = source
    local ped = GetPlayerPed(src)

    if not ped or ped == 0 then return end
    if GetEntityHealth(ped) <= 0 then return end

    local maxHealth = GetEntityMaxHealth(ped)
    SetEntityHealth(ped, maxHealth)

    TriggerClientEvent('enty_framework:client:healthRestored', src)
end)

RegisterNetEvent('enty_framework:server:setArmor', function()
    local src = source
    local ped = GetPlayerPed(src)

    if not ped or ped == 0 then return end
    if GetEntityHealth(ped) <= 0 then return end

    local maxArmor = GetPlayerMaxArmour(src)
    SetPedArmour(ped, maxArmor)

    TriggerClientEvent('enty_framework:client:armorRestored', src)
end)
