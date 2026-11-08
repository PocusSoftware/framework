---@class ProphuntDisguiseState
---@field model integer index into `Prophunt.models`
---@field variation integer
---@field placed boolean
---@field heading number

---@class ProphuntClientState
---@field sides table<integer, string>? server id -> side, nil outside of prop hunt
---@field disguises table<integer, ProphuntDisguiseState> server id -> disguise of a hidden prop
---@field found table<integer, boolean>
---@field wins table<integer, integer>
---@field hiding boolean
---@field round integer
---@field rounds integer
---@field hideEndsAt number? game timer when the hunters are let go
---@field endsAt number? game timer when the round runs out
local state = {
    sides = nil,
    disguises = {},
    found = {},
    wins = {},
    hiding = false,
    round = 0,
    rounds = 0,
    hideEndsAt = nil,
    endsAt = nil,
}

return state
