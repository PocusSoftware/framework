local dbMoney = lib.require('server.database.money')
local dbStats = lib.require('server.database.stats')
local dbXP = lib.require('server.database.xp')
local Config = lib.require('shared.config')

RegisterNetEvent('enty_framework:server:PlayerDead', function(killer, victim)
    if killer == 0 or victim == 0 then return end

    local killerPed = GetPlayerPed(killer)
    local victimPed = GetPlayerPed(victim)

    if not killerPed or not victimPed or killerPed == 0 or victimPed == 0 then return end
    if GetEntityHealth(victimPed) > 0 then return end

    local moneyMin = Config.Rewards.kill.money.min or 100
    local moneyMax = Config.Rewards.kill.money.max or 500
    local xpMin = Config.Rewards.kill.xp.min or 10
    local xpMax = Config.Rewards.kill.xp.max or 30

    dbMoney.AddPlayerMoney(killer, math.random(moneyMin, moneyMax))
    dbStats.AddPlayerKill(killer)
    dbStats.AddPlayerDeath(victim)
    dbXP.AddPlayerXP(killer, math.random(xpMin, xpMax))
    local killerName = GetPlayerName(killer)
    local victimName = GetPlayerName(victim)
    TriggerClientEvent('enty_framework:client:KillFeed', -1, victimName, killerName)
end)
