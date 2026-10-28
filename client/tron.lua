local Config = require('shared.config')

local TRON <const> = Config.Tron
local COLORS <const> = TRON.colors
local TRAIL_HEIGHT <const> = TRON.trailHeight
local TRAIL_POINTS <const> = TRON.trailPoints
local POINT_DISTANCE <const> = TRON.trailPointDistance
local WALL_ALPHA <const> = 140
local SAMPLE_INTERVAL <const> = 50
local IDLE_WAIT <const> = 500
local SPECTATE_HEIGHT <const> = 25.0
local INPUT_VEH_EXIT <const> = 75

---@type table<integer, integer>? server id -> colour index, nil outside of tron
local riders
---@type integer?
local round
---@type table<integer, vector3[]>
local trails = {}

local function isRiding()
    return riders ~= nil and riders[lib.cache.serverId] ~= nil
end

local function isSpectating()
    return riders ~= nil and round ~= nil and riders[lib.cache.serverId] == nil
end

lib.onClient(lib.CLIENT_EVENT.TRON_STATE, function(payload)
    if payload.riders == nil then
        riders, round, trails = nil, nil, {}
        lib.cache.set('outfit', nil)
        return
    end

    local newRiders = {}
    for serverId, color in pairs(payload.riders) do
        local id = tonumber(serverId) --[[@as integer]]
        newRiders[id] = color
    end

    if payload.round ~= round then
        trails = {}
    end

    for serverId in pairs(trails) do
        if newRiders[serverId] == nil then
            trails[serverId] = nil
        end
    end

    riders, round = newRiders, payload.round

    local color = newRiders[lib.cache.serverId]
    if color then
        lib.cache.set('outfit', COLORS[color].outfit)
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

-- Records where every rider of the round has been.
CreateThread(function()
    while true do
        if not (riders and round) then
            Wait(IDLE_WAIT)
        else
            for serverId in pairs(riders) do
                recordPosition(serverId)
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

--- Hides an eliminated rider above the arena. The next round's spawn makes them visible again.
local function parkSpectator()
    local ped = lib.cache.ped
    if not lib.cache.spawned or not IsEntityVisible(ped) then return end

    local center = TRON.center
    SetEntityVisible(ped, false, false)
    SetEntityCollision(ped, false, false)
    SetEntityCoordsNoOffset(ped, center.x, center.y, center.z + SPECTATE_HEIGHT, false, false, false)
    FreezeEntityPosition(ped, true)
end

-- Draws the light walls, keeps riders on their bike and parks eliminated riders.
CreateThread(function()
    while true do
        if not riders then
            Wait(IDLE_WAIT)
        else
            drawTrails(riders)

            if isRiding() then
                DisableControlAction(0, INPUT_VEH_EXIT, true)
            elseif isSpectating() then
                parkSpectator()
            end

            Wait(0)
        end
    end
end)
