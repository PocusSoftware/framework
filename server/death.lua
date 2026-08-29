local Config = lib.require('server.config')
local dbMoney = lib.require('server.database.money')
local dbStats = lib.require('server.database.stats')
local dbXP = lib.require('server.database.xp')
local games = lib.require('server.gamemodes.games')
local damageRules = lib.require('server.gamemodes.damage')

---@type table<number, { health: number, armor: number, time: number }>
local hitEntities = {}

---@enum PedFlag
local PED_FLAG = {
    DONT_ACTIVATE_RAGDOLL_FROM_ANY_PED_IMPACT = 89,
    DONT_ACTIVATE_RAGDOLL_FROM_ELECTROCUTION = 110,
    DISABLE_BLOOD_POOL_CREATION = 153,
    CAN_LOSE_PROPS_ON_DAMAGE = 228,
    DISABLE_HELMET_ARMOR = 438,
    IGNORE_BEING_ON_FIRE = 430,
    PED_FLAG_BLOCK_ELECTRIC_WEAPON_DAMAGE = 461,
}

---@param killer number
---@param victim number
local function HandlePlayerDeath(killer, victim)
    if killer == 0 or victim == 0 then return end
    if lib.state.get(victim, 'deathHandled') then return end

    local killerPed = GetPlayerPed(tostring(killer))
    local victimPed = GetPlayerPed(tostring(victim))

    if not killerPed or not victimPed or killerPed == 0 or victimPed == 0 then return end
    if GetEntityHealth(victimPed) > 0 then return end

    local victimGameId = games.getFromPlayer(victim)
    if victimGameId == nil or victimGameId ~= games.getFromPlayer(killer) then return end

    lib.state.set(victim, 'deathHandled', true)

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

    if not hitEntities[victimNetId] then
        hitEntities[victimNetId] = {
            health = currentHealth,
            armor = currentArmor,
            time = os.time(),
        }
    end

    local damage = 0
    local isArmorHit = false

    if currentArmor < hitEntities[victimNetId].armor then
        damage = hitEntities[victimNetId].armor - currentArmor
        isArmorHit = true
    else
        damage = hitEntities[victimNetId].health - currentHealth
    end

    if os.time() - hitEntities[victimNetId].time > 30 then
        hitEntities[victimNetId] = nil
    end

    if not damage or damage == 0 then
        damage = maxHealth - currentHealth
    end

    hitEntities[victimNetId] = {
        health = currentHealth,
        armor = currentArmor,
        time = os.time(),
    }

    TriggerClientEvent('pocus_framework:client:damageDealt', attackerSrc, damage, isArmorHit, hitCoords)

    if currentHealth <= 0 then
        hitEntities[victimNetId] = nil

        local victimSrc = NetworkGetEntityOwner(victim)

        if victimSrc and victimSrc > 0 then
            HandlePlayerDeath(attackerSrc, victimSrc)
        end
    end
end)

RegisterNetEvent('pocus_framework:server:playerDied', function()
    if GetInvokingResource() then return end
    local victim = source
    if lib.state.get(victim, 'deathHandled') then return end
    lib.state.set(victim, 'deathHandled', true)
    games.reportDeath(victim, nil)
end)

RegisterNetEvent('pocus_framework:server:playerSpawned', function()
    if GetInvokingResource() then return end
    local src = source
    lib.state.set(src, 'deathHandled', nil)

    local ped = GetPlayerPed(src)
    for _, flag in pairs(PED_FLAG) do
        SetPedConfigFlag(ped, flag, true)
    end
    SetPedConfigFlag(ped, PED_FLAG.CAN_LOSE_PROPS_ON_DAMAGE, false)
end)
