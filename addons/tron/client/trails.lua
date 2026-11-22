local Config = require('addons.tron.config.shared')
local state = require('addons.tron.client.state')
local trailWindow = require('addons.tron.shared.trail')

local TRON <const> = Config.Tron
local COLORS <const> = TRON.colors
local TRAIL_HEIGHT <const> = TRON.trailHeight
local POINT_DISTANCE <const> = TRON.trailPointDistance
local TRAIL_OFFSET <const> = TRON.trailOffset
local FADE_POINTS <const> = TRON.trailFadePoints
local VANISH_TIME <const> = TRON.trailVanishTime * 1000
local TAIL_MIN <const> = 0.25
local WALL_ALPHA <const> = 60
local EDGE_THICKNESS <const> = 0.04
local SAMPLE_INTERVAL <const> = 50

local DrawPoly, DrawLine = DrawPoly, DrawLine

---@class VanishingTrail
---@field points TronTrail
---@field rgb integer[]
---@field startedAt integer

---@type table<integer, TronTrail>
local active = {}
---@type VanishingTrail[] trails of crashed riders, drawn fading away and harmless
local vanishing = {}

local trails = {}

---@param ped integer
---@return vector3
local function trailEnd(ped)
    local vehicle = GetVehiclePedIsIn(ped, false)
    local entity = vehicle ~= 0 and vehicle or ped
    return GetEntityCoords(ped) - GetEntityForwardVector(entity) * TRAIL_OFFSET
end

---@param serverId integer
local function recordPosition(serverId)
    local player = GetPlayerFromServerId(serverId)
    if player == -1 then return end

    local trail = active[serverId] or trailWindow.new()
    active[serverId] = trail

    local position = trailEnd(GetPlayerPed(player))
    local last = trail[#trail]
    if last and #(position - last) < POINT_DISTANCE then return end

    trailWindow.push(trail, position)
end

trails.startRecording = lib.activeLoop(function() return state.riders and state.running end, function()
    local now = GetGameTimer()
    local ready, graceUntil = state.ready, state.graceUntil
    for serverId in pairs(state.riders --[[@as table<integer, integer>]]) do
        if ready[serverId] and now >= (graceUntil[serverId] or 0) then
            recordPosition(serverId)
        end
    end
    return SAMPLE_INTERVAL
end)

---@param a vector3
---@param b vector3
---@param r integer
---@param g integer
---@param bl integer
---@param fade number 1 fully shown, 0 gone
local function drawWall(a, b, r, g, bl, fade)
    local wallAlpha = math.floor(WALL_ALPHA * fade)
    local edgeAlpha = math.floor(255 * fade)
    local ax, ay, az = a.x, a.y, a.z
    local bx, by, bz = b.x, b.y, b.z
    local atz, btz = az + TRAIL_HEIGHT, bz + TRAIL_HEIGHT

    DrawPoly(ax, ay, az, bx, by, bz, bx, by, btz, r, g, bl, wallAlpha)
    DrawPoly(bx, by, btz, ax, ay, atz, ax, ay, az, r, g, bl, wallAlpha)
    DrawPoly(bx, by, btz, bx, by, bz, ax, ay, az, r, g, bl, wallAlpha)
    DrawPoly(ax, ay, az, ax, ay, atz, bx, by, btz, r, g, bl, wallAlpha)
    DrawLine(ax, ay, atz, bx, by, btz, r, g, bl, edgeAlpha)
    DrawLine(ax, ay, atz - EDGE_THICKNESS, bx, by, btz - EDGE_THICKNESS, r, g, bl, edgeAlpha)
    DrawLine(ax, ay, az, bx, by, bz, r, g, bl, math.floor(120 * fade))
end

---@param trail TronTrail
---@param rgb integer[]
---@param fade number the whole trail's visibility on top
local function drawTrail(trail, rgb, fade)
    local r, g, b = rgb[1], rgb[2], rgb[3]
    local start = trail.start
    for i = start + 1, #trail do
        drawWall(trail[i - 1], trail[i], r, g, b, (TAIL_MIN + (1.0 - TAIL_MIN) * math.min((i - start) / FADE_POINTS, 1.0)) * fade)
    end
end

---@param colors table<integer, integer> server id -> colour index
function trails.draw(colors)
    local ready = state.ready
    for serverId, trail in pairs(active) do
        local color = colors[serverId] and COLORS[colors[serverId]]
        if color then
            local rgb = color.rgb
            drawTrail(trail, rgb, 1.0)

            local player = GetPlayerFromServerId(serverId)
            local count = trailWindow.count(trail)
            if count > 0 and ready[serverId] and player ~= -1 then
                drawWall(trail[#trail], trailEnd(GetPlayerPed(player)), rgb[1], rgb[2], rgb[3], TAIL_MIN + (1.0 - TAIL_MIN) * math.min(count / FADE_POINTS, 1.0))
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

---Drops the trails of riders that crashed or left, fading them out while the match runs. Runs before the new state is taken over.
---@param newReady table<integer, boolean>
---@param newLives table<integer, integer>
---@param running boolean
function trails.update(newReady, newLives, running)
    local riders = state.riders
    for serverId, trail in pairs(active) do
        if not newReady[serverId] or newLives[serverId] == nil or not running then
            active[serverId] = nil
            local color = riders and riders[serverId] and COLORS[riders[serverId]]
            if color and trailWindow.count(trail) > 1 and running then
                vanishing[#vanishing + 1] = { points = trail, rgb = color.rgb, startedAt = GetGameTimer() }
            end
        end
    end
end

function trails.reset()
    active = {}
    vanishing = {}
end

return trails
