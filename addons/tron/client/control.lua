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

---@param ctx EcsContext
local function controlBike(ctx)
    local vehicle = lib.cache.vehicle
    if not vehicle then return end

    if knockOffPed ~= lib.cache.ped then
        knockOffPed = lib.cache.ped
        SetPedCanBeKnockedOffVehicle(lib.cache.ped, KNOCK_OFF_NEVER)
    end

    if GetEntitySpeed(vehicle) < MIN_SPEED then
        SetVehicleForwardSpeed(vehicle, MIN_SPEED)
    end

    local localPlayer = ctx.resource(client.LocalPlayer)
    local kind = localPlayer.heldPowerup
    if kind == '' or not IsControlJustPressed(0, INPUT_VEH_HORN) then return end

    localPlayer.heldPowerup = ''
    lib.sounds.play(kind)
    if kind == 'boost' then
        SetVehicleForwardSpeed(vehicle, GetEntitySpeed(vehicle) + POWERUPS.boostSpeed)
    elseif kind == 'zoned' then
        localPlayer.zonedUntil = ctx.now + POWERUPS.zonedDuration * 1000
        SetTimeScale(POWERUPS.zonedTimeScale)
    elseif kind == 'hop' then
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
        local state = ctx.resource(client.LocalPlayer)
        local playing = tron.inPlay(ctx.resource(tron.MatchClock).phase)
        local riding = playing and rider and ctx.has(rider, tron.OnBike) and not IsEntityDead(lib.cache.ped)
        if state.zonedUntil ~= 0 and (not riding or ctx.now >= state.zonedUntil) then
            state.zonedUntil = 0
            SetTimeScale(1.0)
        end
        if rider then DisableControlAction(0, INPUT_VEH_EXIT, true) end
        if riding then
            controlBike(ctx)
        else
            knockOffPed = 0
            if state.heldPowerup ~= '' then state.heldPowerup = '' end
            if playing and not rider then parkSpectator() end
        end
    end,
}

---@type EcsSystemSpec
local showSpawnProtection = {
    name = 'ShowSpawnProtection',
    phase = 'write',
    interval = PROTECTION_INTERVAL,
    reads = { ecsCore.Player, tron.Rider, tron.Protected },
    run = function(ctx)
        local rider = myRider(ctx)
        local untilTime = rider and ctx.read(rider, tron.Protected, 'endsAt')
        client.protect(untilTime ~= nil and untilTime > ctx.now)
    end,
}

---@type EcsSystemSpec
local applyPowerup = {
    name = 'ApplyPowerup',
    phase = 'apply',
    receives = { client.PowerupGranted },
    reads = { ecsCore.Player, tron.Rider },
    resources = { read = { tron.MatchClock }, write = { client.LocalPlayer } },
    run = function(ctx)
        local granted = ctx.received(client.PowerupGranted)
        if granted.count == 0 or not tron.inPlay(ctx.resource(tron.MatchClock).phase) then return end
        local rider = myRider(ctx)
        if not rider or not ctx.has(rider, tron.OnBike) or IsEntityDead(lib.cache.ped) then return end

        -- One slot. The most recent pickup replaces an unused one.
        local kind = granted.kind[granted.count]
        ctx.resource(client.LocalPlayer).heldPowerup = kind
        lib.sounds.play('pickup')
        ui.feed(lib.locale('tron.powerup_' .. kind))
        ui.effect('appear', GetEntityCoords(lib.cache.ped))
    end,
}

return {
    controlBikeOrSpectate = controlBikeOrSpectate,
    showSpawnProtection = showSpawnProtection,
    applyPowerup = applyPowerup,
}
