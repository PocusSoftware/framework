local buckets = require('core.server.gamemodes.buckets')
local runtime = require('core.server.gamemodes.games.runtime')

---@class GameSafezone
---@field bucket integer
---@field boundary GameModeSafezone
---@field pending table<integer, integer> deadline for the new spawn position to replicate

---@param zone GameSafezone
---@param coords vector3|vector4
local function contains(zone, coords)
    return #(coords.xy - zone.boundary.coords.xy) <= zone.boundary.radius
end

---@param zone GameSafezone
---@param player integer
local function protected(zone, player)
    if GetPlayerRoutingBucket(tostring(player)) == zone.bucket then return true end
    local ped = GetPlayerPed(tostring(player))
    return ped ~= 0 and contains(zone, GetEntityCoords(ped))
end

---@param game Game
---@param boundary GameModeSafezone
local function create(game, boundary)
    ---@type GameSafezone
    local zone = { bucket = buckets.getAvailable(), boundary = boundary, pending = {} }
    game.safezone = zone

    -- A colshape filtered to the arena bucket would lose the player on transfer.
    runtime.addTick(game.id, 100, function()
        local now = GetGameTimer()
        for i = 1, #game.players do
            local player = game.players[i]
            local src = tostring(player)
            local ped = GetPlayerPed(src)
            if ped ~= 0 then
                local inside = contains(zone, GetEntityCoords(ped))
                if inside or now >= (zone.pending[player] or 0) then
                    zone.pending[player] = nil
                    local target = inside and zone.bucket or game.bucket
                    if GetPlayerRoutingBucket(src) ~= target then
                        SetPlayerRoutingBucket(src, target)
                        lib.emitClient(player, inside and lib.CLIENT_EVENT.ZONE_ENTERED or lib.CLIENT_EVENT.ZONE_EXITED, {})
                    end
                end
            end
        end
    end)
end

---@param game Game
---@param player integer
---@param coords vector4
local function spawn(game, player, coords)
    local zone = game.safezone
    if not zone then return end
    local inside = contains(zone, coords)
    zone.pending[player] = inside and GetGameTimer() + 5000 or nil
    SetPlayerRoutingBucket(tostring(player), inside and zone.bucket or game.bucket)
end

return { create = create, spawn = spawn, protected = protected }
