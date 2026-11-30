local lib = _G.lib
local addTask = lib.tick.add

---@param active fun(): any checked before every tick, the loop ends once it is falsy
---@param tick fun(): integer? the wait in ms until the next tick, nil for the next frame
---@param onStop fun()? runs when the loop ends, also when a tick errored
---@return fun() start
function lib.activeLoop(active, tick, onStop)
    local running = false

    local function run()
        if not active() then return false end
        return tick() or 0
    end

    local function stopped()
        running = false
        if onStop then onStop() end
    end

    return function()
        if running or not active() then return end
        running = true
        addTask(run, 0, stopped)
    end
end
