local Config = require('addons.tron.config.shared')
local state = require('addons.tron.client.state')
local trails = require('addons.tron.client.trails')
local matchHud = require('addons.tron.client.hud')
local drawTrails = trails.draw
local drawMatchHud = matchHud.draw
local ui = lib.ui

lib.sounds.register({
    crash = { name = 'Crash', set = 'DLC_Biker_DL_Sounds' },
    boost = { name = 'Use_Boost', set = 'DLC_Biker_DL_Sounds' },
    hop = { name = 'Use_Bunnyhop', set = 'DLC_Biker_DL_Sounds' },
    zoned = { name = 'Use_Zoned', set = 'DLC_Biker_DL_Sounds' },
})

local TRON <const> = Config.Tron
local COLORS <const> = TRON.colors
local POWERUPS <const> = TRON.powerups
local SUDDEN_DEATH <const> = TRON.suddenDeath
local MIN_SPEED <const> = TRON.minSpeed
local RESPAWN_GRACE <const> = TRON.respawnGrace * 1000
local SPECTATE_HEIGHT <const> = 25.0
local INPUT_VEH_EXIT <const> = 75
local INPUT_VEH_HORN <const> = 86
local MARKER_SPHERE <const> = 28
local MARKER_PICKUP <const> = 32
local SHARD_DURATION <const> = 4000
local KNOCK_OFF_DEFAULT <const> = 0
local KNOCK_OFF_NEVER <const> = 1
local PICKUP_COLORS <const> = {
    boost = { 255, 200, 0 },
    zoned = { 0, 200, 255 },
    hop = { 120, 255, 80 },
}

---@type integer? colour of the outfit the player wears
local outfitColor

local function isRiding()
    local riders = state.riders
    return riders ~= nil and riders[lib.cache.serverId] ~= nil
end

local function reset()
    SetPedCanBeKnockedOffVehicle(lib.cache.ped, KNOCK_OFF_DEFAULT)
    state.riders, state.running, state.lives, state.ready, state.pickups = nil, false, {}, {}, {}
    state.zoneStart, state.endsAt, state.hasHop, state.graceUntil = nil, nil, false, {}
    outfitColor = nil
    trails.reset()
    matchHud.reset()
    lib.cache.set('outfit', nil)
end

---@param ped integer
---@param invincible boolean
local function setInvincible(ped, invincible)
    local vehicle = GetVehiclePedIsIn(ped, false)
    for _, entity in ipairs({ ped, vehicle }) do
        if entity ~= 0 then
            SetEntityInvincible(entity, invincible)
            if invincible then
                SetEntityAlpha(entity, 150, false)
            else
                ResetEntityAlpha(entity)
            end
        end
    end
end

local function startInvincibility()
    local graceEndsAt = GetGameTimer() + RESPAWN_GRACE
    CreateThread(function()
        while GetGameTimer() < graceEndsAt and isRiding() do
            setInvincible(lib.cache.ped, true)
            Wait(100)
        end
        setInvincible(lib.cache.ped, false)
    end)
end

---@param color integer
---@return GameOutfit
local function outfitFor(color)
    local outfit = table.clone(TRON.outfit)
    local texture = COLORS[color].texture

    for kind, slots in pairs(TRON.outfitColored) do
        local variations = table.clone(outfit[kind])
        outfit[kind] = variations
        for _, slot in ipairs(slots) do
            variations[slot] = table.clone(variations[slot])
            variations[slot].texture = texture
        end
    end
    return outfit
end

local startDrawing

lib.onClient(lib.CLIENT_EVENT.TRON_STATE, function(payload)
    if payload.riders == nil then
        reset()
        return
    end

    local newRiders, newLives, newReady = {}, {}, {}
    for serverId, color in pairs(payload.riders) do
        local id = tonumber(serverId) --[[@as integer]]
        newRiders[id] = color
        newLives[id] = payload.lives[serverId]
        newReady[id] = payload.ready[serverId] == true
    end

    trails.update(newReady, newLives, payload.running)

    local ready, lives, graceUntil = state.ready, state.lives, state.graceUntil
    for serverId in pairs(newReady) do
        if newReady[serverId] and not ready[serverId] then
            graceUntil[serverId] = GetGameTimer() + RESPAWN_GRACE
        end
    end

    local me = lib.cache.serverId
    local running = state.running
    local justSpawned = newReady[me] and not ready[me]
    local justOut = running and lives[me] ~= nil and newLives[me] == nil
    local suddenDeathStarted = state.zoneStart == nil and payload.zoneElapsed ~= nil

    if running and payload.running then
        for serverId, previous in pairs(lives) do
            if (newLives[serverId] or 0) < previous then
                lib.sounds.play('crash')
                break
            end
        end
    end

    state.riders, state.lives, state.ready, state.running = newRiders, newLives, newReady, payload.running
    state.pickups = payload.pickups or {}
    state.zoneStart = payload.zoneElapsed and GetGameTimer() - payload.zoneElapsed or nil
    state.endsAt = payload.timeLeft and GetGameTimer() + payload.timeLeft or nil
    matchHud.rebuild()
    trails.startRecording()
    startDrawing()

    if suddenDeathStarted then
        lib.sounds.play('flash')
        ui.shard(lib.locale('tron.sudden_death_title'), lib.locale('tron.sudden_death'), SHARD_DURATION)
    elseif justOut then
        ui.shard(lib.locale('tron.out_title'), lib.locale('tron.out'), SHARD_DURATION)
    end

    local color = newRiders[me]
    if color and color ~= outfitColor then
        outfitColor = color
        lib.cache.set('outfit', outfitFor(color))
    end

    if justSpawned then
        startInvincibility()
    end
end)

lib.onClient(lib.CLIENT_EVENT.TRON_CRASHED, function()
    local vehicle = GetVehiclePedIsIn(lib.cache.ped, false)
    if vehicle ~= 0 then
        NetworkExplodeVehicle(vehicle, true, false, false)
    end
    SetEntityHealth(lib.cache.ped, 0)
end)

lib.onClient(lib.CLIENT_EVENT.TRON_POWERUP, function(payload)
    local kind = payload.kind
    ui.feed(lib.locale('tron.powerup_' .. kind))
    ui.effect('appear', GetEntityCoords(lib.cache.ped))

    if kind == 'hop' then
        lib.sounds.play('pickup')
        state.hasHop = true
        return
    end
    lib.sounds.play(kind)

    local vehicle = GetVehiclePedIsIn(lib.cache.ped, false)
    if vehicle == 0 then return end

    if kind == 'boost' then
        SetVehicleForwardSpeed(vehicle, GetEntitySpeed(vehicle) + POWERUPS.boostSpeed)
    elseif kind == 'zoned' then
        SetTimeScale(POWERUPS.zonedTimeScale)
        SetTimeout(POWERUPS.zonedDuration * 1000, function()
            SetTimeScale(1.0)
        end)
    end
end)

local function drawPickups()
    for _, pickup in pairs(state.pickups) do
        local r, g, b = table.unpack(PICKUP_COLORS[pickup.kind] or { 255, 255, 255 })
        local c = pickup.coords
        ---@diagnostic disable-next-line: param-type-mismatch
        DrawMarker(MARKER_PICKUP, c.x, c.y, c.z, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.5, 1.5, 1.5, r, g, b, 200, true, true, 2, true, nil, nil, false)
    end
end

local function drawZone()
    local zoneStart = state.zoneStart
    if zoneStart == nil then return end

    local progress = math.min((GetGameTimer() - zoneStart) / (SUDDEN_DEATH.shrinkTime * 1000), 1.0)
    local diameter = (SUDDEN_DEATH.startRadius + (SUDDEN_DEATH.endRadius - SUDDEN_DEATH.startRadius) * progress) * 2
    local center = TRON.center
    ---@diagnostic disable-next-line: param-type-mismatch
    DrawMarker(MARKER_SPHERE, center.x, center.y, center.z, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, diameter, diameter, diameter, 255, 40, 40, 60, false, false, 2, false, nil, nil, false)
end

local function controlBike()
    DisableControlAction(0, INPUT_VEH_EXIT, true)

    local vehicle = GetVehiclePedIsIn(lib.cache.ped, false)
    if vehicle == 0 or not state.running or not state.ready[lib.cache.serverId] or IsEntityDead(lib.cache.ped) then return end

    SetPedCanBeKnockedOffVehicle(lib.cache.ped, KNOCK_OFF_NEVER)

    if GetEntitySpeed(vehicle) < MIN_SPEED then
        SetVehicleForwardSpeed(vehicle, MIN_SPEED)
    end

    if state.hasHop and IsControlJustPressed(0, INPUT_VEH_HORN) then
        state.hasHop = false
        lib.sounds.play('hop')
        local velocity = GetEntityVelocity(vehicle)
        SetEntityVelocity(vehicle, velocity.x, velocity.y, velocity.z + POWERUPS.hopVelocity)
    end
end

local function parkSpectator()
    if not lib.cache.spawned or not IsEntityVisible(lib.cache.ped) then return end

    local center = TRON.center
    SetEntityVisible(lib.cache.ped, false, false)
    SetEntityCollision(lib.cache.ped, false, false)
    SetEntityCoordsNoOffset(lib.cache.ped, center.x, center.y, center.z + SPECTATE_HEIGHT, false, false, false)
    FreezeEntityPosition(lib.cache.ped, true)
end

startDrawing = lib.activeLoop(function() return state.riders end, function()
    local riders = state.riders --[[@as table<integer, integer>]]
    local riding = riders[lib.cache.serverId] ~= nil

    drawTrails(riders)
    drawPickups()
    drawZone()
    drawMatchHud(riding)

    if riding then
        controlBike()
    elseif state.running then
        parkSpectator()
    end
end)
