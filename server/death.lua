local Config = require('server.config')
local dbMoney = require('server.database.money')
local dbStats = require('server.database.stats')
local dbXP = require('server.database.xp')
local games = require('server.gamemodes.games')
local damageRules = require('server.gamemodes.damage')

---@type table<integer, { health: number, armor: number, time: number }>
local hitEntities = {}

---@type table<integer, { attacker: integer, weapon: integer, time: integer }> last engine-reported hit per victim src, used to corroborate client-reported kills
local lastHit = {}

---@type integer ms
local HIT_CORROBORATION_WINDOW <const> = 2000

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

---@param killer integer
---@param victim integer
---@param weapon integer?
local function HandlePlayerDeath(killer, victim, weapon)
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

    games.reportDeath(victim, killer, weapon)
end

AddEventHandler('weaponDamageEvent', function(_, data)
    local hitGlobalIds = data.hitGlobalIds
    if not hitGlobalIds or #hitGlobalIds == 0 then return end

    if not games.hasPlayersInGames() then return end

    local victim = NetworkGetEntityFromNetworkId(hitGlobalIds[1])
    if not victim or victim == 0 or not DoesEntityExist(victim) then return end
    if not IsPedAPlayer(victim) then return end

    local victimSrc = NetworkGetEntityOwner(victim)
    if not victimSrc or victimSrc <= 0 then return end

    local gameId = games.getFromPlayer(victimSrc)
    if not gameId then return end

    local attacker = NetworkGetEntityFromNetworkId(data.parentGlobalId)
    if attacker and attacker ~= 0 then
        local attackerSrc = NetworkGetEntityOwner(attacker)
        if attackerSrc and attackerSrc > 0 then
            lastHit[victimSrc] = { attacker = attackerSrc, weapon = data.weaponType & 0xFFFFFFFF, time = GetGameTimer() }
        end
    end

    local mode = games.getMode(gameId)
    if mode and mode.headshotOnly and not damageRules.isHeadshot(data.hitComponent) then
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
    local now = os.time()

    local last = hitEntities[victimNetId]
    if not last then
        last = { health = currentHealth, armor = currentArmor, time = now }
        hitEntities[victimNetId] = last
    end

    local damage
    local hitType = 'health'

    if currentArmor < last.armor then
        damage = last.armor - currentArmor
        hitType = 'armor'
    else
        damage = last.health - currentHealth
    end

    if damage == 0 then
        damage = maxHealth - currentHealth
    end

    last.health = currentHealth
    last.armor = currentArmor
    last.time = now

    TriggerClientEvent('pocus_framework:client:damageDealt', attackerSrc, damage, hitType, hitCoords)

    if currentHealth <= 0 then
        hitEntities[victimNetId] = nil

        local victimSrc = NetworkGetEntityOwner(victim)

        if victimSrc and victimSrc > 0 then
            local hit = lastHit[victimSrc]
            lastHit[victimSrc] = nil

            local killer, weapon = victimSrc, nil
            if hit and hit.attacker == attackerSrc and GetGameTimer() - hit.time < HIT_CORROBORATION_WINDOW then
                killer, weapon = hit.attacker, hit.weapon
            end

            HandlePlayerDeath(killer, victimSrc, weapon)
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

    local ped = GetPlayerPed(src)
    if ped == 0 or GetEntityHealth(ped) <= 0 then return end

    lib.state.set(src, 'deathHandled', nil)

    for _, flag in pairs(PED_FLAG) do
        SetPedConfigFlag(ped, flag, true)
    end
    SetPedConfigFlag(ped, PED_FLAG.CAN_LOSE_PROPS_ON_DAMAGE, false)
end)
