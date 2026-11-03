local Wait = Wait
local setmetatable = setmetatable

local lib = _G.lib

---@param active fun(): any checked before every tick, the loop ends once it is falsy
---@param tick fun(): integer? the wait in ms until the next tick, nil for the next frame
---@param onStop fun()? runs when the loop ends, also when a tick errored
---@return fun() start
function lib.activeLoop(active, tick, onStop)
    local running = false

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
        CreateThread(loop)
    end
end
