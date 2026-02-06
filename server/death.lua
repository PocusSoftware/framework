local Config = lib.require('server.config')
local dbMoney = lib.require('server.database.money')
local dbStats = lib.require('server.database.stats')
local dbXP = lib.require('server.database.xp')

local hitEntities = {}

local function HandlePlayerDeath(killer, victim)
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
end

RegisterNetEvent('enty_framework:server:EntityDamaged', function(victimNetId, _, hitCoords)
    if GetInvokingResource() then return end
    local attackerSrc = source
    local victim = NetworkGetEntityFromNetworkId(victimNetId)

    if not victim or victim == 0 then return end
    if not DoesEntityExist(victim) then return end

    local maxHealth = GetEntityMaxHealth(victim)
    local currentHealth = GetEntityHealth(victim)
    local currentArmor = GetPedArmour(victim)

    if not hitEntities[victim] then
        hitEntities[victim] = {
            health = currentHealth,
            armor = currentArmor,
            time = os.time(),
        }
    end

    local damage = 0
    local isArmorHit = false

    if currentArmor < hitEntities[victim].armor then
        damage = hitEntities[victim].armor - currentArmor
        isArmorHit = true
    else
        damage = hitEntities[victim].health - currentHealth
    end

    if os.time() - hitEntities[victim].time > 30 then
        hitEntities[victim] = nil
    end

    if not damage or damage == 0 then
        damage = maxHealth - currentHealth
    end

    hitEntities[victim] = {
        health = currentHealth,
        armor = currentArmor,
        time = os.time(),
    }

    TriggerClientEvent('enty_framework:client:ShowDamage', attackerSrc, damage, isArmorHit, hitCoords)

    if currentHealth <= 0 then
        hitEntities[victim] = nil

        local victimSrc = NetworkGetEntityOwner(victim)

        if victimSrc and victimSrc > 0 then
            HandlePlayerDeath(attackerSrc, victimSrc)
        end
    end
end)

RegisterNetEvent('enty_framework:server:PlayerDead', function()
    if GetInvokingResource() then return end
    -- Intentionally does nothing; kill crediting is handled
    -- server-side in EntityDamaged when health reaches 0.
    -- This event previously accepted killer/victim from the client,
    -- which allowed cheaters to spoof kills.
end)
