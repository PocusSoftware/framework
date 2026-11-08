local config = require('addons.tron.config.shared')

local TRON <const> = config.Tron
local POWERUPS <const> = TRON.powerups

local pickups = {}

---@param tron TronGame
---@param player integer
---@param position vector3
---@return boolean picked
function pickups.collect(tron, player, position)
    for id, pickup in pairs(tron.pickups) do
        if #(pickup.coords - position) <= POWERUPS.pickupRadius then
            tron.pickups[id] = nil
            lib.emitClient(player, lib.CLIENT_EVENT.TRON_POWERUP, { kind = pickup.kind })
            return true
        end
    end
    return false
end

---@param tron TronGame
---@return boolean added
function pickups.spawn(tron)
    local count = 0
    for _ in pairs(tron.pickups) do count += 1 end
    if count >= POWERUPS.max then return false end

    local angle = math.random() * math.pi * 2
    local distance = math.sqrt(math.random()) * POWERUPS.spawnRadius
    local center = TRON.center
    local kinds = POWERUPS.kinds

    tron.nextPickupId += 1
    tron.pickups[tron.nextPickupId] = {
        kind = kinds[math.random(#kinds)],
        coords = vec3(center.x + math.cos(angle) * distance, center.y + math.sin(angle) * distance, center.z + 0.5),
    }
    return true
end

return pickups
