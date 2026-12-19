local CreateThread = Citizen.RawCreateThread or CreateThread
local GetGameTimer = GetGameTimer
local Wait = Wait
local xpcall = xpcall
local traceback = debug.traceback
local trace = Citizen.Trace
local maxinteger = math.maxinteger

local lib = _G.lib

local MAX_SLACK <const> = lib.isServer and 0 or 50
local GRID <const> = lib.isServer and 0 or 250

---@alias TickRun fun(now: integer): integer|false|nil

---@class TickTask
---@field run TickRun
---@field interval integer
---@field due integer
---@field slack integer
---@field onStop fun()?
---@field stopped boolean
---@field stop fun(self: TickTask)

---@type TickTask[]
local tasks = {}
local count = 0
local nextDue = 0
local wakeAt = 0
local sleeping = false
local generation = 0
local running = false

---@param err any
local function report(err)
    trace(('^1SCRIPT ERROR: %s^7\n'):format(err))
end

---@param task TickTask
local function finish(task)
    task.stopped = true
    local onStop = task.onStop
    if onStop == nil then return end

    task.onStop = nil
    local ok, err = xpcall(onStop, traceback)
    if not ok then report(err) end
end

---@param task TickTask
local function stop(task)
    if task.stopped then return end
    finish(task)
end

local function loop()
    local gen = generation
    while count > 0 do
        local now = GetGameTimer()
        if now >= nextDue then
            local soonest = maxinteger
            local i = 1
            while i <= count do
                local task = tasks[i]
                if not task.stopped and now + task.slack >= task.due then
                    local ok, result = xpcall(task.run, traceback, now)
                    if not ok then
                        report(result)
                        finish(task)
                    elseif result == false then
                        finish(task)
                    else
                        local interval = result or task.interval
                        local slack = interval // 4
                        task.slack = slack < MAX_SLACK and slack or MAX_SLACK
                        local due = (now < task.due and task.due or now) + interval
                        if GRID > 0 and interval >= GRID then
                            due = (due + GRID - 1) // GRID * GRID
                        end
                        task.due = due
                    end
                end

                if task.stopped then
                    tasks[i] = tasks[count]
                    tasks[count] = nil
                    count -= 1
                else
                    if task.due < soonest then soonest = task.due end
                    i += 1
                end
            end
            nextDue = soonest
            if count == 0 then break end
        end

        local sleep = nextDue - now
        if sleep < 0 then sleep = 0 end
        wakeAt = now + sleep
        sleeping = true
        Wait(sleep)
        if gen ~= generation then return end
        sleeping = false
    end
    running = false
end

lib.tick = {}

---@param run TickRun
---@param interval integer?
---@param onStop fun()?
---@param delay integer?
---@return TickTask
function lib.tick.add(run, interval, onStop, delay)
    local due = GetGameTimer() + (delay or 0)
    interval = interval or 0
    local slack = interval // 4
    local task = { run = run, interval = interval, due = due, slack = slack < MAX_SLACK and slack or MAX_SLACK, onStop = onStop, stopped = false, stop = stop }
    count += 1
    tasks[count] = task

    if not running then
        running = true
        nextDue = due
        CreateThread(loop)
    else
        if due < nextDue then nextDue = due end
        if sleeping and due < wakeAt then
            generation += 1
            sleeping = false
            CreateThread(loop)
        end
    end
    return task
end
