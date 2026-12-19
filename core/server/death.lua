local safezone = require('core.server.gamemodes.games.safezone')
local games = require('core.server.gamemodes.games')
local gameState = require('core.server.gamemodes.games.state')
local gameEcs = require('core.server.gamemodes.ecs')
local damageRules = require('core.server.gamemodes.damage')
local serverConfig = require('core.config.server')

local HEADSHOT_DAMAGE <const> = serverConfig.HeadshotOnly.damage

local CAN_LOSE_PROPS_ON_DAMAGE <const> = 228

---@enum PedFlag
local PED_FLAG <const> = {
    DONT_ACTIVATE_RAGDOLL_FROM_ANY_PED_IMPACT = 89,
    DONT_ACTIVATE_RAGDOLL_FROM_ELECTROCUTION = 110,
    DISABLE_BLOOD_POOL_CREATION = 153,
    DISABLE_HELMET_ARMOR = 438,
    IGNORE_BEING_ON_FIRE = 430,
    BLOCK_ELECTRIC_WEAPON_DAMAGE = 461,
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

    attackerSrc = gameState.toPlayer(attackerSrc)
    local attackerGame = gameState.playerToGame[attackerSrc]
    if attackerGame and attackerGame.safezone and safezone.protected(attackerGame.safezone, attackerSrc) then
        CancelEvent()
        return
    end

    ---@type integer[]?
    local hitGlobalIds = data.hitGlobalIds
    if not hitGlobalIds or #hitGlobalIds == 0 then
        if not data.hitGlobalId or data.hitGlobalId == 0 then return end
        hitGlobalIds = { data.hitGlobalId }
    end

    -- Check every target before the headshot path can award a kill.
    ---@type integer?, integer?
    local victimPed, victimSrc
    for i = 1, #hitGlobalIds do
        local ped = NetworkGetEntityFromNetworkId(hitGlobalIds[i])
        local target = getPlayerSrc(ped)
        local game = target and gameState.playerToGame[target]
        if target and game and game.safezone and (game ~= attackerGame or safezone.protected(game.safezone, target)) then
            CancelEvent()
            return
        end
        if i == 1 then victimPed, victimSrc = ped, target end
    end
    if not victimPed or not victimSrc then return end

    local gameId <const> = games.getFromPlayer(victimSrc)
    if not gameId then return end

    local mode <const> = games.getMode(gameId)
    if mode?.noDamage then
        CancelEvent()
        return
    end

    if mode?.headshotOnly then
        CancelEvent()

        if attackerSrc ~= victimSrc and
        damageRules.isHeadshot(data.hitComponent) and
        games.getFromPlayer(attackerSrc) == gameId and
        GetEntityHealth(victimPed) > 0 and
        GetEntityHealth(GetPlayerPed(attackerSrc)) > 0 then
            games.creditDeath(victimSrc, attackerSrc)
            lib.emitClient(victimSrc, lib.CLIENT_EVENT.DAMAGE_TAKEN, { damage = HEADSHOT_DAMAGE })
            lib.emitClient(attackerSrc, lib.CLIENT_EVENT.DAMAGE_DEALT, {
                damage = HEADSHOT_DAMAGE,
                hitType = 'health',
                hitCoords = GetEntityCoords(victimPed),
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
    ---@type number
    local armourLost <const> = oldArmour - armour
    ---@type number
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

    local game = gameState.playerToGame[src]
    if game then
        gameEcs.emitForPlayer(game, src, lib.ecs.core.PlayerSpawned, GetGameTimer())
    end

    for _, flag in pairs(PED_FLAG) do
        SetPedConfigFlag(ped, flag, true)
    end
    SetPedConfigFlag(ped, CAN_LOSE_PROPS_ON_DAMAGE, false)
end)
