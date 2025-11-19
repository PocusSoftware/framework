local dbMoney = lib.require('server.database.money')
local dbStats = lib.require('server.database.stats')
local dbXP = lib.require('server.database.xp')

RegisterNetEvent('enty_framework:server:PlayerDead',
    function(
      killer,
      victim)
        if killer == 0 or victim == 0 then return end
        local killerPed = GetPlayerPed(killer)
        local victimPed = GetPlayerPed(victim)
        if not killerPed or not victimPed or killerPed == 0 or victimPed == 0 then return end
        if GetEntityHealth(victimPed) > 0 then return end
        local killerCoords = GetEntityCoords(killerPed)
        local victimCoords = GetEntityCoords(victimPed)
        local distance = #(killerCoords - victimCoords)
        if distance > 40.0 then return end
        dbMoney.AddPlayerMoney(killer, math.random(100, 500))
        dbStats.AddPlayerKill(killer)
        dbStats.AddPlayerDeath(victim)
        dbXP.AddPlayerXP(killer, math.random(10, 30))
        local killerName = GetPlayerName(killer)
        local victimName = GetPlayerName(victim)
        TriggerClientEvent('enty_framework:client:KillFeed', -1, victimName,
            killerName)
    end)
