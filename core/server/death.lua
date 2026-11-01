local games = require('core.server.gamemodes.games')
local damageRules = require('core.server.gamemodes.damage')
local serverConfig = require('core.server.config')

local HEADSHOT_DAMAGE <const> = serverConfig.HeadshotOnly.damage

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

AddEventHandler('weaponDamageEvent', function(attackerSrc, data)
    if not games.hasPlayersInGames() then return end

    local hitGlobalIds = data.hitGlobalIds
    if not hitGlobalIds or #hitGlobalIds == 0 then return end

    local victimSrc <const> = getPlayerSrc(NetworkGetEntityFromNetworkId(hitGlobalIds[1]))
    if not victimSrc then return end

    local gameId <const> = games.getFromPlayer(victimSrc)
    if not gameId then return end

    local mode <const> = games.getMode(gameId)
    -- Weapons deal no damage there either (client/damage.lua), nothing is left on the shooter's screen.
    if mode?.noDamage then
        CancelEvent()
        return
    end

    -- The shooter's weapons deal no damage there (client/damage.lua), so cancelling cannot leave
    -- a hit on the shooter's screen the victim never took. A headshot is dealt by the victim.
    if mode?.headshotOnly then
        CancelEvent()
        if damageRules.isHeadshot(data.hitComponent) and games.getFromPlayer(attackerSrc) == gameId then
            games.creditDeath(victimSrc, attackerSrc)
            lib.emitClient(victimSrc, lib.CLIENT_EVENT.DAMAGE_TAKEN, { damage = HEADSHOT_DAMAGE })
            -- The victim deals it to themselves, so the health change has no attacker to tell.
            lib.emitClient(attackerSrc, lib.CLIENT_EVENT.DAMAGE_DEALT, {
                damage = HEADSHOT_DAMAGE,
                hitType = 'health',
                hitCoords = GetEntityCoords(GetPlayerPed(tostring(victimSrc))),
            })
        end
        return
    end

    if mode?.teams and not mode.friendlyFire then
        local victimTeam <const> = games.getTeam(victimSrc)
        if victimTeam and victimTeam == games.getTeam(attackerSrc) and games.getFromPlayer(attackerSrc) == gameId then
            CancelEvent()
        end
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
    local killerSrc <const> = attackerSrc and attackerSrc ~= victimSrc and games.getFromPlayer(attackerSrc) == gameId and attackerSrc or nil
    local weapon <const> = killerSrc and weaponHash ~= 0 and weaponHash & 0xFFFFFFFF or nil

    games.reportDeath(victimSrc, killerSrc, weapon)
end)

lib.onServer(lib.SERVER_EVENT.PLAYER_SPAWNED, function(src)
    local ped = GetPlayerPed(src)
    if ped == 0 or GetEntityHealth(ped) <= 0 then return end

    for _, flag in pairs(PED_FLAG) do
        SetPedConfigFlag(ped, flag, true)
    end
    SetPedConfigFlag(ped, PED_FLAG.CAN_LOSE_PROPS_ON_DAMAGE, false)
end)
