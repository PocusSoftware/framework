local Config = require('addons.tron.config.shared')
local tron = require('addons.tron.shared.components')

local TRON <const> = Config.Tron
local MARKER_SPHERE <const> = 28
local MARKER_RING <const> = 25
local PICKUP_DIAMETER <const> = TRON.powerups.pickupRadius * 2
local PICKUPS <const> = {
    boost = { icon = 22, rgb = { 255, 200, 0 } },
    zoned = { icon = 24, rgb = { 0, 200, 255 } },
    hop = { icon = 20, rgb = { 120, 255, 80 } },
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
            local style = PICKUPS[pickups.kind[i]]
            local rgb = style.rgb
            local x, y, z = pickups.x[i], pickups.y[i], pickups.z[i]
            ---@diagnostic disable-next-line: param-type-mismatch
            DrawMarker(MARKER_RING, x, y, z - 0.45, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, PICKUP_DIAMETER, PICKUP_DIAMETER, 1.0, rgb[1], rgb[2], rgb[3], 190, false, false, 2, false, nil, nil, false)
            ---@diagnostic disable-next-line: param-type-mismatch
            DrawMarker(style.icon, x, y, z + 0.8, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.5, 1.5, 1.5, rgb[1], rgb[2], rgb[3], 240, true, true, 2, false, nil, nil, false)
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

        local diameter = tron.zoneRadius(ctx.now, startedAt) * 2
        local center = TRON.coords
        ---@diagnostic disable-next-line: param-type-mismatch
        DrawMarker(MARKER_SPHERE, center.x, center.y, center.z, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, diameter, diameter, diameter, 255, 40, 40, 60, false, false, 2, false, nil, nil, false)
    end,
}

return { drawPickups = drawPickups, drawZone = drawZone }
