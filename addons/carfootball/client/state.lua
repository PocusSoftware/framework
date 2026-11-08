local config = require('addons.carfootball.config.shared')

local BOOST <const> = config.CarFootball.boost

---@class CarFootballClientState
---@field inGame boolean
---@field running boolean
---@field overtime boolean
---@field endsAt number? game timer when time runs out, nil while the clock is stopped
---@field stoppedTime number? ms left on the stopped clock
---@field ballNetId integer?
---@field scores table<string, integer>
---@field boost number
---@field boostCooldownUntil number game timer until which an emptied boost waits before it refills
---@field beamsUntil number game timer when the jump's steam beams end
---@field vehicleIndex integer index into `CarFootball.vehicles` the game plays with
local state = {
    inGame = false,
    running = false,
    overtime = false,
    endsAt = nil,
    stoppedTime = nil,
    ballNetId = nil,
    scores = { a = 0, b = 0 },
    boost = BOOST.max,
    boostCooldownUntil = 0,
    beamsUntil = 0,
    vehicleIndex = 1,
}

return state
