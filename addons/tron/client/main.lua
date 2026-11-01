local Config = require('addons.tron.shared.config')
local hud = lib.hud
local ui = lib.ui

-- The mode's own GTA frontend sounds for `ui.sound`, played by the native UI pack.
lib.ui.defineSounds({
    crash = { name = 'Crash', set = 'DLC_Biker_DL_Sounds' },
    boost = { name = 'Use_Boost', set = 'DLC_Biker_DL_Sounds' },
    hop = { name = 'Use_Bunnyhop', set = 'DLC_Biker_DL_Sounds' },
    zoned = { name = 'Use_Zoned', set = 'DLC_Biker_DL_Sounds' },
})

local TRON <const> = Config.Tron
local COLORS <const> = TRON.colors
local POWERUPS <const> = TRON.powerups
local SUDDEN_DEATH <const> = TRON.suddenDeath
local TRAIL_HEIGHT <const> = TRON.trailHeight
local TRAIL_POINTS <const> = TRON.trailPoints
local POINT_DISTANCE <const> = TRON.trailPointDistance
local TRAIL_OFFSET <const> = TRON.trailOffset
local FADE_POINTS <const> = TRON.trailFadePoints
local VANISH_TIME <const> = TRON.trailVanishTime * 1000
local TAIL_MIN <const> = 0.25 -- visibility of a trail's very end
local MIN_SPEED <const> = TRON.minSpeed
local RESPAWN_GRACE <const> = TRON.respawnGrace * 1000
local WALL_ALPHA <const> = 60 -- see-through like the Deadline walls, the solid top edge carries the colour
local EDGE_THICKNESS <const> = 0.04 -- metres between the top edge lines
local SAMPLE_INTERVAL <const> = 50
local SPECTATE_HEIGHT <const> = 25.0
local INPUT_VEH_EXIT <const> = 75
local INPUT_VEH_HORN <const> = 86
local MARKER_SPHERE <const> = 28
local MARKER_PICKUP <const> = 32
local SHARD_DURATION <const> = 4000
local KNOCK_OFF_DEFAULT <const> = 0
local KNOCK_OFF_NEVER <const> = 1
local SUDDEN_DEATH_RGB <const> = { 255, 60, 60 }
-- The locales load before this file, the HUD texts are looked up once instead of every frame.
local TEXTS <const> = {
    suddenDeath = lib.locale('tron.hud_sudden_death'),
    time = lib.locale('tron.hud_time'),
}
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
---@type table<integer, integer> server id -> game timer their spawn protection ends, no trail until then
local graceUntil = {}
---@type table<string, { kind: string, coords: vector3 }>
local pickups = {}
---@type number? game timer when the sudden death dome started shrinking
local zoneStart
---@type number? game timer when time runs out
local endsAt
---@type table<integer, vector3[]>
local trails = {}
---@class VanishingTrail
---@field points vector3[]
---@field rgb integer[]
---@field startedAt integer

---@type VanishingTrail[] trails of crashed riders, drawn fading away and harmless
local vanishing = {}
local hasHop = false
---@type integer? colour of the outfit the player wears
local outfitColor

---@class TronBar
---@field title string
---@field value string
---@field rgb integer[]

---@type TronBar[] every rider's lives, built when the state changes instead of every frame
local bars = {}

---@return TronBar[]
local function buildBars()
    local list = {}
    for serverId, color in pairs(riders --[[@as table<integer, integer>]]) do
        local name = GetPlayerName(GetPlayerFromServerId(serverId))
        list[#list + 1] = { title = name, value = lib.locale('tron.hud_lives', lives[serverId] or 0), rgb = COLORS[color].rgb }
    end
    return list
end

local function isRiding()
    return riders ~= nil and riders[lib.cache.serverId] ~= nil
end

local function isSpectating()
    return riders ~= nil and running and riders[lib.cache.serverId] == nil
end

local function reset()
    SetPedCanBeKnockedOffVehicle(lib.cache.ped, KNOCK_OFF_DEFAULT)
    riders, running, lives, ready, pickups, zoneStart, endsAt, trails, hasHop, outfitColor = nil, false, {}, {}, {}, nil, nil, {}, false, nil
    graceUntil = {}
    vanishing = {}
    bars = {}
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
    local graceEndsAt = GetGameTimer() + RESPAWN_GRACE
    CreateThread(function()
        while GetGameTimer() < graceEndsAt and isRiding() do
            setInvincible(ped, true)
            Wait(100)
        end
        setInvincible(ped, false)
    end)
end

--- The Deadline suit in the rider's colour.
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

-- The loops further down, they only run while tron does.
local startRecording, startDrawing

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

    -- A rider who crashed (no longer ready) or is out starts a fresh wall, the old one fades
    -- away. The lives sudden death sets end no wall.
    for serverId, trail in pairs(trails) do
        if not newReady[serverId] or newLives[serverId] == nil or not payload.running then
            trails[serverId] = nil
            local color = riders and riders[serverId] and COLORS[riders[serverId]]
            if color and #trail > 1 and payload.running then
                vanishing[#vanishing + 1] = { points = trail, rgb = color.rgb, startedAt = GetGameTimer() }
            end
        end
    end

    -- Matches the server, a rider who just got on their bike leaves no trail during the grace.
    for serverId in pairs(newReady) do
        if newReady[serverId] and not ready[serverId] then
            graceUntil[serverId] = GetGameTimer() + RESPAWN_GRACE
        end
    end

    local me = lib.cache.serverId
    local justSpawned = newReady[me] and not ready[me]
    local justOut = running and lives[me] ~= nil and newLives[me] == nil
    local suddenDeathStarted = zoneStart == nil and payload.zoneElapsed ~= nil

    -- The Deadline crash for every rider who just lost a life.
    if running and payload.running then
        for serverId, previous in pairs(lives) do
            if (newLives[serverId] or 0) < previous then
                ui.sound('crash')
                break
            end
        end
    end

    riders, lives, ready, running = newRiders, newLives, newReady, payload.running
    pickups = payload.pickups or {}
    zoneStart = payload.zoneElapsed and GetGameTimer() - payload.zoneElapsed or nil
    endsAt = payload.timeLeft and GetGameTimer() + payload.timeLeft or nil
    bars = buildBars()
    startRecording()
    startDrawing()

    if suddenDeathStarted then
        ui.sound('flash')
        ui.shard(lib.locale('tron.sudden_death_title'), lib.locale('tron.sudden_death'), SHARD_DURATION)
    elseif justOut then
        ui.shard(lib.locale('tron.out_title'), lib.locale('tron.out'), SHARD_DURATION)
    end

    -- Only on a new colour, every new outfit table is applied again.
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
    local ped = lib.cache.ped
    local vehicle = GetVehiclePedIsIn(ped, false)
    if vehicle ~= 0 then
        NetworkExplodeVehicle(vehicle, true, false, false)
    end
    SetEntityHealth(ped, 0)
end)

lib.onClient(lib.CLIENT_EVENT.TRON_POWERUP, function(payload)
    local kind = payload.kind
    ui.feed(lib.locale('tron.powerup_' .. kind))
    ui.effect('appear', GetEntityCoords(lib.cache.ped))

    if kind == 'hop' then
        ui.sound('pickup')
        hasHop = true
        return
    end
    ui.sound(kind)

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



--- Where a rider's trail comes out, the back of their bike. Matches the server's `trailEnd`.
---@param ped integer
---@return vector3
local function trailEnd(ped)
    local vehicle = GetVehiclePedIsIn(ped, false)
    local entity = vehicle ~= 0 and vehicle or ped
    return GetEntityCoords(ped) - GetEntityForwardVector(entity) * TRAIL_OFFSET
end

--- Adds the back of the rider's bike to their trail once it moved far enough from the last point.
---@param serverId integer
local function recordPosition(serverId)
    local player = GetPlayerFromServerId(serverId)
    if player == -1 then return end

    local trail = trails[serverId] or {}
    trails[serverId] = trail

    local position = trailEnd(GetPlayerPed(player))
    local last = trail[#trail]
    if last and #(position - last) < POINT_DISTANCE then return end

    trail[#trail + 1] = position
    if #trail > TRAIL_POINTS then
        table.remove(trail, 1)
    end
end

-- Records where every rider has been while the match runs.
startRecording = lib.activeLoop(function() return riders and running end, function()
    local now = GetGameTimer()
    for serverId in pairs(riders --[[@as table<integer, integer>]]) do
        if ready[serverId] and now >= (graceUntil[serverId] or 0) then
            recordPosition(serverId)
        end
    end
    return SAMPLE_INTERVAL
end)

local DrawPoly, DrawLine = DrawPoly, DrawLine

---@param a vector3
---@param b vector3
---@param r integer
---@param g integer
---@param bl integer
---@param fade number 1 fully shown, 0 gone
local function drawWall(a, b, r, g, bl, fade)
    -- Runs for every segment every frame, so plain numbers instead of new vectors.
    local wallAlpha = math.floor(WALL_ALPHA * fade)
    local edgeAlpha = math.floor(255 * fade)
    local ax, ay, az = a.x, a.y, a.z
    local bx, by, bz = b.x, b.y, b.z
    local atz, btz = az + TRAIL_HEIGHT, bz + TRAIL_HEIGHT

    -- Both windings, so the wall shows from either side.
    DrawPoly(ax, ay, az, bx, by, bz, bx, by, btz, r, g, bl, wallAlpha)
    DrawPoly(bx, by, btz, ax, ay, atz, ax, ay, az, r, g, bl, wallAlpha)
    DrawPoly(bx, by, btz, bx, by, bz, ax, ay, az, r, g, bl, wallAlpha)
    DrawPoly(ax, ay, az, ax, ay, atz, bx, by, btz, r, g, bl, wallAlpha)
    -- A bright top edge drawn twice for some thickness, and a faint line where the wall meets the ground.
    DrawLine(ax, ay, atz, bx, by, btz, r, g, bl, edgeAlpha)
    DrawLine(ax, ay, atz - EDGE_THICKNESS, bx, by, btz - EDGE_THICKNESS, r, g, bl, edgeAlpha)
    DrawLine(ax, ay, az, bx, by, bz, r, g, bl, math.floor(120 * fade))
end

--- A trail from its end to its newest point, the oldest `FADE_POINTS` fading out. The end
--- stays faintly visible, it is still deadly.
---@param trail vector3[]
---@param rgb integer[]
---@param fade number the whole trail's visibility on top
local function drawTrail(trail, rgb, fade)
    local r, g, b = rgb[1], rgb[2], rgb[3]
    for i = 2, #trail do
        drawWall(trail[i - 1], trail[i], r, g, b, (TAIL_MIN + (1.0 - TAIL_MIN) * math.min((i - 1) / FADE_POINTS, 1.0)) * fade)
    end
end

---@param colors table<integer, integer> server id -> colour index
local function drawTrails(colors)
    for serverId, trail in pairs(trails) do
        local color = colors[serverId] and COLORS[colors[serverId]]
        if color then
            local rgb = color.rgb
            drawTrail(trail, rgb, 1.0)

            -- The newest bit up to the bike, so the wall stays on its back between points.
            local player = GetPlayerFromServerId(serverId)
            if #trail > 0 and ready[serverId] and player ~= -1 then
                drawWall(trail[#trail], trailEnd(GetPlayerPed(player)), rgb[1], rgb[2], rgb[3], TAIL_MIN + (1.0 - TAIL_MIN) * math.min(#trail / FADE_POINTS, 1.0))
            end
        end
    end

    local now = GetGameTimer()
    for i = #vanishing, 1, -1 do
        local trail = vanishing[i]
        local left = 1.0 - (now - trail.startedAt) / VANISH_TIME
        if left <= 0.0 then
            table.remove(vanishing, i)
        else
            drawTrail(trail.points, trail.rgb, left)
        end
    end
end

local function drawPickups()
    for _, pickup in pairs(pickups) do
        local r, g, b = table.unpack(PICKUP_COLORS[pickup.kind] or { 255, 255, 255 })
        local c = pickup.coords
        -- No texture dictionary means the plain marker, an empty string crashes the native.
        ---@diagnostic disable-next-line: param-type-mismatch
        DrawMarker(MARKER_PICKUP, c.x, c.y, c.z, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.5, 1.5, 1.5, r, g, b, 200, true, true, 2, true, nil, nil, false)
    end
end

local function drawZone()
    if zoneStart == nil then return end

    local progress = math.min((GetGameTimer() - zoneStart) / (SUDDEN_DEATH.shrinkTime * 1000), 1.0)
    local diameter = (SUDDEN_DEATH.startRadius + (SUDDEN_DEATH.endRadius - SUDDEN_DEATH.startRadius) * progress) * 2
    local center = TRON.center
    ---@diagnostic disable-next-line: param-type-mismatch
    DrawMarker(MARKER_SPHERE, center.x, center.y, center.z, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, diameter, diameter, diameter, 255, 40, 40, 60, false, false, 2, false, nil, nil, false)
end

--- Keeps the bike from ever stopping and fires a stored hop.
local function controlBike()
    DisableControlAction(0, INPUT_VEH_EXIT, true)

    local ped = lib.cache.ped
    local vehicle = GetVehiclePedIsIn(ped, false)
    if vehicle == 0 or not running or not ready[lib.cache.serverId] or IsEntityDead(ped) then return end

    SetPedCanBeKnockedOffVehicle(ped, KNOCK_OFF_NEVER)

    if GetEntitySpeed(vehicle) < MIN_SPEED then
        SetVehicleForwardSpeed(vehicle, MIN_SPEED)
    end

    if hasHop and IsControlJustPressed(0, INPUT_VEH_HORN) then
        hasHop = false
        ui.sound('hop')
        local velocity = GetEntityVelocity(vehicle)
        SetEntityVelocity(vehicle, velocity.x, velocity.y, velocity.z + POWERUPS.hopVelocity)
    end
end

---@type InstructionalButton[]?
local hopButtons

--- GTA Online style timer bars: time or sudden death at the bottom, the riders' lives above.
local function drawHud()
    if not running then return end

    if zoneStart then
        ui.timerBar(1, TEXTS.suddenDeath, '', SUDDEN_DEATH_RGB)
    elseif endsAt then
        local left = endsAt - GetGameTimer()
        ui.timerBar(1, TEXTS.time, hud.formatTime(left))
        ui.timerWarning('tron', left)
    end

    for i = 1, #bars do
        local bar = bars[i]
        ui.timerBar(i + 1, bar.title, bar.value, bar.rgb)
    end

    if hasHop and isRiding() then
        hopButtons = hopButtons or { { control = INPUT_VEH_HORN, label = lib.locale('tron.button_hop') } }
        ui.instructional(hopButtons)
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
startDrawing = lib.activeLoop(function() return riders end, function()
    drawTrails(riders --[[@as table<integer, integer>]])
    drawPickups()
    drawZone()
    drawHud()

    if isRiding() then
        controlBike()
    elseif isSpectating() then
        parkSpectator()
    end
end)
