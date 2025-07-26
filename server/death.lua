RegisterNetEvent('enty_framework:server:PlayerDead',
    function(
        killer,
        victim,
        weapon)
        if GetEntityHealth(GetPlayerPed(victim)) > 0 then return end
        local killerPed = GetPlayerPed(killer)
        local victimPed = GetPlayerPed(victim)
        local killerCoords = GetEntityCoords(killerPed)
        local victimCoords = GetEntityCoords(victimPed)
        local distance = #(killerCoords - victimCoords)
        if distance > 40.0 then return end
        AddPlayerMoney(killer, math.random(100, 500))
        AddPlayerKill(killer)
        AddPlayerDeath(victim)
        local killerName = GetPlayerName(killer)
        local victimName = GetPlayerName(victim)
        -- Send kill feed to all clients
        TriggerClientEvent('enty_framework:client:KillFeed', -1, victimName,
            killerName,
            weapon)
    end)
