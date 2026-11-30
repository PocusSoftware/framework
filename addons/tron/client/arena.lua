local Config = require('addons.tron.config.shared')
local tron = require('addons.tron.shared.components')

local TRON <const> = Config.Tron
local SUDDEN_DEATH <const> = TRON.suddenDeath
local MARKER_SPHERE <const> = 28
local MARKER_PICKUP <const> = 32
local WHITE <const> = { 255, 255, 255 }
local PICKUP_COLORS <const> = {
    boost = { 255, 200, 0 },
    zoned = { 0, 200, 255 },
    hop = { 120, 255, 80 },
}

local DrawMarker = DrawMarker

---@type EcsSystemSpec
local drawPickups = {
    name = 'DrawPickups',
    phase = 'write',
    query = { with = { tron.Pickup } },
    reads = { tron.Pickup },
    run = function(ctx)
        local pickups = ctx.view(tron.Pickup) --[[@as TronPickupStore]]
        for i = 1, pickups.count do
            local rgb = PICKUP_COLORS[pickups.kind[i]] or WHITE
            ---@diagnostic disable-next-line: param-type-mismatch
            DrawMarker(MARKER_PICKUP, pickups.x[i], pickups.y[i], pickups.z[i], 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.5, 1.5, 1.5, rgb[1], rgb[2], rgb[3], 200, true, true, 2, true, nil, nil, false)
        end
    end,
}

---@type EcsSystemSpec
local drawZone = {
    name = 'DrawZone',
    phase = 'write',
    resources = { read = { tron.MatchClock } },
    run = function(ctx)
        local startedAt = ctx.resource(tron.MatchClock).suddenDeathStartedAt
        if startedAt == 0 then return end

        local progress = math.min((ctx.now - startedAt) / (SUDDEN_DEATH.shrinkTime * 1000), 1.0)
        local diameter = (SUDDEN_DEATH.startRadius + (SUDDEN_DEATH.endRadius - SUDDEN_DEATH.startRadius) * progress) * 2
        local center = TRON.coords
        ---@diagnostic disable-next-line: param-type-mismatch
        DrawMarker(MARKER_SPHERE, center.x, center.y, center.z, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, diameter, diameter, diameter, 255, 40, 40, 60, false, false, 2, false, nil, nil, false)
    end,
}

return { drawPickups = drawPickups, drawZone = drawZone }
