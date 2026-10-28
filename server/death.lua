local Config = require('server.config')
local dbMoney = require('server.database.money')
local dbStats = require('server.database.stats')
local dbXP = require('server.database.xp')
local dbEvents = require('server.events')
local games = require('server.gamemodes.games')
local damageRules = require('server.gamemodes.damage')

---@enum PedFlag
local PED_FLAG <const> = {
    DONT_ACTIVATE_RAGDOLL_FROM_ANY_PED_IMPACT = 89,
    DONT_ACTIVATE_RAGDOLL_FROM_ELECTROCUTION = 110,
    DISABLE_BLOOD_POOL_CREATION = 153,
    CAN_LOSE_PROPS_ON_DAMAGE = 228,
    DISABLE_HELMET_ARMOR = 438,
    IGNORE_BEING_ON_FIRE = 430,
    PED_FLAG_BLOCK_ELECTRIC_WEAPON_DAMAGE = 461,
}

local ENTITY_TYPE_VEHICLE <const> = 2

---@param ped integer
---@return integer? src
local function getPlayerSrc(ped)
    if ped == 0 or not DoesEntityExist(ped) or not IsPedAPlayer(ped) then return end

    local src <const> = NetworkGetEntityOwner(ped)
    return src > 0 and src or nil
end

---@param attacker integer entity handle from onPed* events, 0 when unknown
---@return integer? src
local function getAttackerSrc(attacker)
    if attacker == 0 or not DoesEntityExist(attacker) then return end

    if GetEntityType(attacker) == ENTITY_TYPE_VEHICLE then
        attacker = GetPedInVehicleSeat(attacker, -1)
    end

    return getPlayerSrc(attacker)
end

---@param killer integer
---@param victim integer
---@param weapon integer?
local function handlePlayerDeath(killer, victim, weapon)
    if killer == victim then
        dbStats.AddPlayerDeath(victim)
        games.reportDeath(victim, nil)
        return
    end

    local moneyMin = Config.Rewards.kill.money.min or 100
    local moneyMax = Config.Rewards.kill.money.max or 500
    local xpMin = Config.Rewards.kill.xp.min or 10
    local xpMax = Config.Rewards.kill.xp.max or 30

    local economy = games.getMode(games.getFromPlayer(killer) --[[@as integer]])?.economy
    if economy then
        dbMoney.AddPlayerMoney(killer, economy, math.random(moneyMin, moneyMax) * dbEvents.getMoneyMultiplier())
    end
    dbStats.AddPlayerKill(killer)
    dbStats.AddPlayerDeath(victim)
    dbXP.AddPlayerXP(killer, math.random(xpMin, xpMax) * dbEvents.getXPMultiplier())

    games.reportDeath(victim, killer, weapon)
end

AddEventHandler('weaponDamageEvent', function(_, data)
    if not games.hasPlayersInGames() then return end

    local hitGlobalIds = data.hitGlobalIds
    if not hitGlobalIds or #hitGlobalIds == 0 then return end

    local victimSrc <const> = getPlayerSrc(NetworkGetEntityFromNetworkId(hitGlobalIds[1]))
    if not victimSrc then return end

    local gameId <const> = games.getFromPlayer(victimSrc)
    if not gameId then return end

    local mode <const> = games.getMode(gameId)
    if mode?.headshotOnly and not damageRules.isHeadshot(data.hitComponent) then
        CancelEvent()
    end
end)

AddEventHandler('onPedHealthChanged', function(ped, oldHealth, health, oldArmour, armour, attacker)
    local armourLost <const> = oldArmour - armour
    local damage <const> = armourLost + oldHealth - health
    if damage <= 0 then return end

    local attackerSrc <const> = getAttackerSrc(attacker)
    if not attackerSrc then return end

    lib.emitClient(attackerSrc, lib.CLIENT_EVENT.DAMAGE_DEALT, {
        damage = damage,
        hitType = armourLost > 0 and 'armor' or 'health',
        hitCoords = GetEntityCoords(ped),
    })
end)

AddEventHandler('onPedDeath', function(ped, attacker, weaponHash)
    local victimSrc <const> = getPlayerSrc(ped)
    if not victimSrc then return end

    local gameId <const> = games.getFromPlayer(victimSrc)
    if not gameId then return end

    local attackerSrc <const> = getAttackerSrc(attacker)
    local killerSrc <const> = attackerSrc and games.getFromPlayer(attackerSrc) == gameId and attackerSrc or victimSrc
    local weapon <const> = killerSrc ~= victimSrc and weaponHash ~= 0 and weaponHash & 0xFFFFFFFF or nil

    handlePlayerDeath(killerSrc, victimSrc, weapon)
end)

lib.onServer(lib.SERVER_EVENT.PLAYER_SPAWNED, function(src)
    local ped = GetPlayerPed(src)
    if ped == 0 or GetEntityHealth(ped) <= 0 then return end

    for _, flag in pairs(PED_FLAG) do
        SetPedConfigFlag(ped, flag, true)
    end
    SetPedConfigFlag(ped, PED_FLAG.CAN_LOSE_PROPS_ON_DAMAGE, false)
end)
