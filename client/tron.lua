local Config = require('shared.config')

local TRON <const> = Config.Tron
local COLORS <const> = TRON.colors
local POWERUPS <const> = TRON.powerups
local SUDDEN_DEATH <const> = TRON.suddenDeath
local TRAIL_HEIGHT <const> = TRON.trailHeight
local TRAIL_POINTS <const> = TRON.trailPoints
local POINT_DISTANCE <const> = TRON.trailPointDistance
local MIN_SPEED <const> = TRON.minSpeed
local RESPAWN_GRACE <const> = TRON.respawnGrace * 1000
local WALL_ALPHA <const> = 140
local SAMPLE_INTERVAL <const> = 50
local IDLE_WAIT <const> = 500
local SPECTATE_HEIGHT <const> = 25.0
local INPUT_VEH_EXIT <const> = 75
local INPUT_VEH_HORN <const> = 86
local MARKER_SPHERE <const> = 28
local MARKER_PICKUP <const> = 32
-- DrawMarker takes a texture dictionary and name, empty for the plain marker.
local NO_TEXTURE <const> = ''
local PICKUP_COLORS <const> = {
    boost = { 255, 200, 0 },
    zoned = { 0, 200, 255 },
    hop = { 120, 255, 80 },
}

---@type table<integer, integer>? server id -> colour index of riders with lives left, nil outside of tron
local riders
local running = false
---@type table<integer, integer> server id -> lives, a change means the rider crashed
local lives = {}
---@type table<integer, boolean> server id -> on their bike, only these leave a trail
local ready = {}
---@type table<string, { kind: string, coords: vector3 }>
local pickups = {}
---@type number? game timer when the sudden death dome started shrinking
local zoneStart
---@type table<integer, vector3[]>
local trails = {}
local hasHop = false

local function isRiding()
    return riders ~= nil and riders[lib.cache.serverId] ~= nil
end

local function isSpectating()
    return riders ~= nil and running and riders[lib.cache.serverId] == nil
end

local function reset()
    riders, running, lives, ready, pickups, zoneStart, trails, hasHop = nil, false, {}, {}, {}, nil, {}, false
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

--- Every new bike starts invincible for a moment, the server lets it through trails meanwhile.
local function startInvincibility()
    local ped = lib.cache.ped
    local endsAt = GetGameTimer() + RESPAWN_GRACE
    CreateThread(function()
        while GetGameTimer() < endsAt and isRiding() do
            setInvincible(ped, true)
            Wait(100)
        end
        setInvincible(ped, false)
    end)
end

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

    -- A rider who crashed or just got their new bike starts a fresh wall.
    for serverId in pairs(trails) do
        if not newReady[serverId] or newLives[serverId] ~= lives[serverId] or not payload.running then
            trails[serverId] = nil
        end
    end

    local me = lib.cache.serverId
    local justSpawned = newReady[me] and not ready[me]

    riders, lives, ready, running = newRiders, newLives, newReady, payload.running
    pickups = payload.pickups or {}
    zoneStart = payload.zoneElapsed and GetGameTimer() - payload.zoneElapsed or nil

    local color = newRiders[me]
    if color then
        lib.cache.set('outfit', COLORS[color].outfit)
    end

    if justSpawned then
        startInvincibility()
    end
end)

lib.onClient(lib.CLIENT_EVENT.TRON_CRASHED, function()
    local ped = lib.cache.ped
    local vehicle = GetVehiclePedIsIn(ped, false)
    if vehicle ~= 0 then
        NetworkExplodeVehicle(vehicle, true, false, false)
    end
    SetEntityHealth(ped, 0)
end)

lib.onClient(lib.CLIENT_EVENT.TRON_POWERUP, function(payload)
    local kind = payload.kind
    lib.notify({ title = 'Tron', description = lib.locale('tron.powerup_' .. kind), type = 'info' })

    if kind == 'hop' then
        hasHop = true
        return
    end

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



--- Adds the rider's position to their trail once they moved far enough from the last point.
---@param serverId integer
local function recordPosition(serverId)
    local player = GetPlayerFromServerId(serverId)
    if player == -1 then return end

    local trail = trails[serverId] or {}
    trails[serverId] = trail

    local position = GetEntityCoords(GetPlayerPed(player))
    local last = trail[#trail]
    if last and #(position - last) < POINT_DISTANCE then return end

    trail[#trail + 1] = position
    if #trail > TRAIL_POINTS then
        table.remove(trail, 1)
    end
end

-- Records where every rider has been while the match runs.
CreateThread(function()
    while true do
        if not (riders and running) then
            Wait(IDLE_WAIT)
        else
            for serverId in pairs(riders) do
                if ready[serverId] then
                    recordPosition(serverId)
                end
            end
            Wait(SAMPLE_INTERVAL)
        end
    end
end)

---@param a vector3
---@param b vector3
---@param r integer
---@param g integer
---@param bl integer
local function drawWall(a, b, r, g, bl)
    local at = a + vec3(0.0, 0.0, TRAIL_HEIGHT)
    local bt = b + vec3(0.0, 0.0, TRAIL_HEIGHT)

    -- Both windings, so the wall shows from either side.
    DrawPoly(a.x, a.y, a.z, b.x, b.y, b.z, bt.x, bt.y, bt.z, r, g, bl, WALL_ALPHA)
    DrawPoly(bt.x, bt.y, bt.z, at.x, at.y, at.z, a.x, a.y, a.z, r, g, bl, WALL_ALPHA)
    DrawPoly(bt.x, bt.y, bt.z, b.x, b.y, b.z, a.x, a.y, a.z, r, g, bl, WALL_ALPHA)
    DrawPoly(a.x, a.y, a.z, at.x, at.y, at.z, bt.x, bt.y, bt.z, r, g, bl, WALL_ALPHA)
    DrawLine(at.x, at.y, at.z, bt.x, bt.y, bt.z, r, g, bl, 255)
end

---@param colors table<integer, integer> server id -> colour index
local function drawTrails(colors)
    for serverId, trail in pairs(trails) do
        local color = colors[serverId] and COLORS[colors[serverId]]
        if color then
            local r, g, b = table.unpack(color.rgb)
            for i = 2, #trail do
                drawWall(trail[i - 1], trail[i], r, g, b)
            end
        end
    end
end

local function drawPickups()
    for _, pickup in pairs(pickups) do
        local r, g, b = table.unpack(PICKUP_COLORS[pickup.kind] or { 255, 255, 255 })
        local c = pickup.coords
        DrawMarker(MARKER_PICKUP, c.x, c.y, c.z, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.5, 1.5, 1.5, r, g, b, 200, true, true, 2, true, NO_TEXTURE, NO_TEXTURE, false)
    end
end

local function drawZone()
    if zoneStart == nil then return end

    local progress = math.min((GetGameTimer() - zoneStart) / (SUDDEN_DEATH.shrinkTime * 1000), 1.0)
    local diameter = (SUDDEN_DEATH.startRadius + (SUDDEN_DEATH.endRadius - SUDDEN_DEATH.startRadius) * progress) * 2
    local center = TRON.center
    DrawMarker(MARKER_SPHERE, center.x, center.y, center.z, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, diameter, diameter, diameter, 255, 40, 40, 60, false, false, 2, false, NO_TEXTURE, NO_TEXTURE, false)
end

--- Keeps the bike from ever stopping and fires a stored hop.
local function controlBike()
    DisableControlAction(0, INPUT_VEH_EXIT, true)

    local ped = lib.cache.ped
    local vehicle = GetVehiclePedIsIn(ped, false)
    if vehicle == 0 or not running or not ready[lib.cache.serverId] or IsEntityDead(ped) then return end

    if GetEntitySpeed(vehicle) < MIN_SPEED then
        SetVehicleForwardSpeed(vehicle, MIN_SPEED)
    end

    if hasHop and IsControlJustPressed(0, INPUT_VEH_HORN) then
        hasHop = false
        local velocity = GetEntityVelocity(vehicle)
        SetEntityVelocity(vehicle, velocity.x, velocity.y, velocity.z + POWERUPS.hopVelocity)
    end
end

--- Hides a rider who is out above the arena.
local function parkSpectator()
    local ped = lib.cache.ped
    if not lib.cache.spawned or not IsEntityVisible(ped) then return end

    local center = TRON.center
    SetEntityVisible(ped, false, false)
    SetEntityCollision(ped, false, false)
    SetEntityCoordsNoOffset(ped, center.x, center.y, center.z + SPECTATE_HEIGHT, false, false, false)
    FreezeEntityPosition(ped, true)
end

-- Draws the arena, controls the bike and parks riders who are out.
CreateThread(function()
    while true do
        if not riders then
            Wait(IDLE_WAIT)
        else
            drawTrails(riders)
            drawPickups()
            drawZone()

            if isRiding() then
                controlBike()
            elseif isSpectating() then
                parkSpectator()
            end

            Wait(0)
        end
    end
end)
