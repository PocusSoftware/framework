RegisterNetEvent('enty_framework:server:PlayerDead',
    function(
      killer,
      victim)
        print(killer, victim)
        if not killer or not victim then return end
        local killerPed = GetPlayerPed(killer)
        local victimPed = GetPlayerPed(victim)
        if not killerPed or not victimPed or killerPed == 0 or victimPed == 0 then return end
        if GetEntityHealth(victimPed) > 0 then return end
        local killerCoords = GetEntityCoords(killerPed)
        local victimCoords = GetEntityCoords(victimPed)
        local distance = #(killerCoords - victimCoords)
        if distance > 40.0 then return end
        AddPlayerMoney(killer, math.random(100, 500))
        AddPlayerKill(killer)
        AddPlayerDeath(victim)
        AddPlayerXP(killer, math.random(10, 30))
        local killerName = GetPlayerName(killer)
        local victimName = GetPlayerName(victim)
        TriggerClientEvent('enty_framework:client:KillFeed', -1, victimName,
            killerName)
    end)
