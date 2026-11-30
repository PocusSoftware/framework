local Config = require('addons.tron.config.shared')
local tron = require('addons.tron.shared.components')
local client = require('addons.tron.client.components')

local ui = lib.ui
local ecsCore = lib.ecs.core

local TRON <const> = Config.Tron
local POWERUPS <const> = TRON.powerups
local MIN_SPEED <const> = TRON.minSpeed
local SPECTATE_HEIGHT <const> = 25.0
local INPUT_VEH_EXIT <const> = 75
local INPUT_VEH_HORN <const> = 86
local KNOCK_OFF_NEVER <const> = 1
local PROTECTION_ALPHA <const> = 150
local PROTECTION_INTERVAL <const> = 100

local knockOffPed = 0

---@param ctx EcsContext
---@return EcsEntity?
local function myRider(ctx)
    local rider = ctx.find(ecsCore.Player, 'serverId', lib.cache.serverId)
    if rider and ctx.has(rider, tron.Rider) and ctx.read(rider, tron.Rider, 'lives') > 0 then
        return rider
    end
    return nil
end

---@param invincible boolean
local function setInvincible(invincible)
    for _, entity in ipairs({ lib.cache.ped, lib.cache.vehicle }) do
        SetEntityInvincible(entity, invincible)
        if invincible then
            SetEntityAlpha(entity, PROTECTION_ALPHA, false)
        else
            ResetEntityAlpha(entity)
        end
    end
end

---@param ctx EcsContext
---@param rider EcsEntity
local function controlBike(ctx, rider)
    DisableControlAction(0, INPUT_VEH_EXIT, true)

    local vehicle = lib.cache.vehicle
    if not vehicle or not tron.inPlay(ctx.resource(tron.MatchClock).phase) or not ctx.has(rider, tron.OnBike) or IsEntityDead(lib.cache.ped) then return end

    if knockOffPed ~= lib.cache.ped then
        knockOffPed = lib.cache.ped
        SetPedCanBeKnockedOffVehicle(lib.cache.ped, KNOCK_OFF_NEVER)
    end

    if GetEntitySpeed(vehicle) < MIN_SPEED then
        SetVehicleForwardSpeed(vehicle, MIN_SPEED)
    end

    local localPlayer = ctx.resource(client.LocalPlayer)
    if localPlayer.hasHop and IsControlJustPressed(0, INPUT_VEH_HORN) then
        localPlayer.hasHop = false
        lib.sounds.play('hop')
        local velocity = GetEntityVelocity(vehicle)
        SetEntityVelocity(vehicle, velocity.x, velocity.y, velocity.z + POWERUPS.hopVelocity)
    end
end

local function parkSpectator()
    if not lib.cache.spawned or not IsEntityVisible(lib.cache.ped) then return end

    local center = TRON.coords
    SetEntityVisible(lib.cache.ped, false, false)
    SetEntityCollision(lib.cache.ped, false, false)
    SetEntityCoordsNoOffset(lib.cache.ped, center.x, center.y, center.z + SPECTATE_HEIGHT, false, false, false)
    FreezeEntityPosition(lib.cache.ped, true)
end

---@type EcsSystemSpec
local controlBikeOrSpectate = {
    name = 'ControlBikeOrSpectate',
    reads = { ecsCore.Player, tron.Rider },
    resources = { read = { tron.MatchClock }, write = { client.LocalPlayer } },
    run = function(ctx)
        local rider = myRider(ctx)
        if rider then
            controlBike(ctx, rider)
            return
        end
        knockOffPed = 0
        if tron.inPlay(ctx.resource(tron.MatchClock).phase) then
            parkSpectator()
        end
    end,
}

---@type EcsSystemSpec
local showSpawnProtection = {
    name = 'ShowSpawnProtection',
    phase = 'write',
    interval = PROTECTION_INTERVAL,
    reads = { ecsCore.Player, tron.Rider },
    resources = { write = { client.LocalPlayer } },
    run = function(ctx)
        local localPlayer = ctx.resource(client.LocalPlayer)
        local rider = myRider(ctx)
        local protected = rider ~= nil and ctx.has(rider, tron.Protected)
        if protected then
            setInvincible(true)
            localPlayer.invincible = true
        elseif localPlayer.invincible then
            setInvincible(false)
            localPlayer.invincible = false
        end
    end,
}

---@type EcsSystemSpec
local applyPowerup = {
    name = 'ApplyPowerup',
    phase = 'apply',
    receives = { client.PowerupGranted },
    resources = { write = { client.LocalPlayer } },
    schedules = { client.ZonedEffectEnded },
    run = function(ctx)
        local granted = ctx.received(client.PowerupGranted)
        for i = 1, granted.count do
            local kind = granted.kind[i]
            ui.feed(lib.locale('tron.powerup_' .. kind))
            ui.effect('appear', GetEntityCoords(lib.cache.ped))

            if kind == 'hop' then
                lib.sounds.play('pickup')
                ctx.resource(client.LocalPlayer).hasHop = true
            else
                lib.sounds.play(kind)
                local vehicle = lib.cache.vehicle
                if vehicle and kind == 'boost' then
                    SetVehicleForwardSpeed(vehicle, GetEntitySpeed(vehicle) + POWERUPS.boostSpeed)
                elseif vehicle and kind == 'zoned' then
                    SetTimeScale(POWERUPS.zonedTimeScale)
                    ctx.emitAfter(POWERUPS.zonedDuration * 1000, client.ZonedEffectEnded)
                end
            end
        end
    end,
}

---@type EcsSystemSpec
local endZonedEffect = {
    name = 'EndZonedEffect',
    phase = 'apply',
    receives = { client.ZonedEffectEnded },
    run = function(ctx)
        if ctx.received(client.ZonedEffectEnded).count > 0 then
            SetTimeScale(1.0)
        end
    end,
}

return {
    controlBikeOrSpectate = controlBikeOrSpectate,
    showSpawnProtection = showSpawnProtection,
    applyPowerup = applyPowerup,
    endZonedEffect = endZonedEffect,
}
