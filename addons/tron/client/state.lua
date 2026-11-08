---@class TronClientState
---@field riders table<integer, integer>? server id -> colour index of riders with lives left, nil outside of tron
---@field running boolean
---@field lives table<integer, integer> server id -> lives, a change means the rider crashed
---@field ready table<integer, boolean> server id -> on their bike, only these leave a trail
---@field graceUntil table<integer, integer> server id -> game timer their spawn protection ends, no trail until then
---@field pickups table<string, { kind: string, coords: vector3 }>
---@field zoneStart number? game timer when the sudden death dome started shrinking
---@field endsAt number? game timer when time runs out
---@field hasHop boolean
local state = {
    riders = nil,
    running = false,
    lives = {},
    ready = {},
    graceUntil = {},
    pickups = {},
    zoneStart = nil,
    endsAt = nil,
    hasHop = false,
}

return state
