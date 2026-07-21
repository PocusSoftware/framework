local Config = elib.require('server.config')
local dbMoney = elib.require('server.database.money')
local dbStats = elib.require('server.database.stats')
local dbXP = elib.require('server.database.xp')
local games = elib.require('server.gamemodes.games')
local damageRules = elib.require('server.gamemodes.damage')

local hitEntities = {}

---@type table<number, boolean>
local deathHandled = {}

---@param killer number
---@param victim number
local function HandlePlayerDeath(killer, victim)
    if killer == 0 or victim == 0 then return end
    if deathHandled[victim] then return end

    local killerPed = GetPlayerPed(tostring(killer))
    local victimPed = GetPlayerPed(tostring(victim))

    if not killerPed or not victimPed or killerPed == 0 or victimPed == 0 then return end
    if GetEntityHealth(victimPed) > 0 then return end

    local victimGameId = games.getFromPlayer(victim)
    if victimGameId == nil or victimGameId ~= games.getFromPlayer(killer) then return end

    deathHandled[victim] = true

    if killer == victim then
        dbStats.AddPlayerDeath(victim)
        games.reportDeath(victim, nil)
        return
    end

    local moneyMin = Config.Rewards.kill.money.min or 100
    local moneyMax = Config.Rewards.kill.money.max or 500
    local xpMin = Config.Rewards.kill.xp.min or 10
    local xpMax = Config.Rewards.kill.xp.max or 30

    dbMoney.AddPlayerMoney(killer, math.random(moneyMin, moneyMax))
    dbStats.AddPlayerKill(killer)
    dbStats.AddPlayerDeath(victim)
    dbXP.AddPlayerXP(killer, math.random(xpMin, xpMax))

    games.reportDeath(victim, killer)
end

AddEventHandler('weaponDamageEvent', function(_, data)
    local hitGlobalIds = data.hitGlobalIds
    if not hitGlobalIds or #hitGlobalIds == 0 then return end

    local victim = NetworkGetEntityFromNetworkId(hitGlobalIds[1])
    if not victim or victim == 0 or not DoesEntityExist(victim) then return end

    local victimSrc = NetworkGetEntityOwner(victim)
    if not victimSrc or victimSrc <= 0 then return end

    local gameId = games.getFromPlayer(victimSrc)
    if not gameId then return end

    local mode = games.getMode(gameId)
    if not mode or not mode.headshotOnly then return end

    if not damageRules.isHeadshot(data.hitComponent) then
        CancelEvent()
    end
end)

RegisterNetEvent('pocus_framework:server:entityDamaged', function(victimNetId, _, hitCoords)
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

    TriggerClientEvent('pocus_framework:client:damageDealt', attackerSrc, damage, isArmorHit, hitCoords)

    if currentHealth <= 0 then
        hitEntities[victim] = nil

        local victimSrc = NetworkGetEntityOwner(victim)

        if victimSrc and victimSrc > 0 then
            HandlePlayerDeath(attackerSrc, victimSrc)
        end
    end
end)

RegisterNetEvent('pocus_framework:server:playerDied', function()
    if GetInvokingResource() then return end
    local victim = source
    if deathHandled[victim] then return end
    deathHandled[victim] = true
    games.reportDeath(victim, nil)
end)

RegisterNetEvent('pocus_framework:server:playerSpawned', function()
    if GetInvokingResource() then return end
    deathHandled[source] = nil
end)
