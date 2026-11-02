local Wait = Wait
local setmetatable = setmetatable

local lib = _G.lib

---@param active fun(): any checked before every tick, the loop ends once it is falsy
---@param tick fun(): integer? the wait in ms until the next tick, nil for the next frame
---@param onStop fun()? runs when the loop ends, also when a tick errored
---@return fun() start
function lib.activeLoop(active, tick, onStop)
    local running = false

    -- Closed on a normal end and when a tick errors, as the telemetry xpcall unwinds the thread.
    -- An error never leaves the loop marked as running for good.
    local stopper = setmetatable({}, {
        __close = function()
            running = false
            if onStop then onStop() end
        end,
    })

    local function loop()
        local _ <close> = stopper
        while active() do
            Wait(tick() or 0)
        end
    end

    return function()
        if running or not active() then return end
        running = true
        -- Looked up now, not localized: this file loads before telemetry wraps CreateThread, and
        -- without that xpcall an erroring thread is never unwound, so `stopper` would not close.
        CreateThread(loop)
    end
end
