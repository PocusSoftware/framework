local SetTimeout = SetTimeout
local os_time = os.time
local os_date = os.date
local xpcall = xpcall
local debug_traceback = debug.traceback

local MAX_SEARCH_MINUTES <const> = 366 * 24 * 60
local MS_PER_MINUTE <const> = 60 * 1000
local SECONDS_PER_MINUTE <const> = 60

---@param field string
---@param min integer
---@param max integer
---@return table<integer, boolean>
local function parseField(field, min, max)
    local values = {}

    for part in field:gmatch('[^,]+') do
        local range, step = part:match('^(.-)/(%d+)$')
        step = tonumber(step) or 1
        if not range then range = part end

        local rangeStart, rangeEnd

        if range == '*' then
            rangeStart, rangeEnd = min, max
        else
            local low, high = range:match('^(%d+)-(%d+)$')
            if low then
                rangeStart, rangeEnd = tonumber(low), tonumber(high)
            else
                rangeStart, rangeEnd = tonumber(range), tonumber(range)
            end
        end

        for i = rangeStart, rangeEnd, step do
            values[i] = true
        end
    end

    return values
end

---@param expression string
---@return table
local function parseCron(expression)
    local fields = {}

    for f in expression:gmatch('%S+') do
        fields[#fields + 1] = f
    end

    assert(#fields == 5, ('Invalid cron expression (expected 5 fields): %s'):format(expression))

    return {
        minute = parseField(fields[1], 0, 59),
        hour = parseField(fields[2], 0, 23),
        dom = parseField(fields[3], 1, 31),
        month = parseField(fields[4], 1, 12),
        dow = parseField(fields[5], 0, 6),
    }
end

---@param parsed table
---@return integer|nil
local function getNextRun(parsed)
    local t = os_time()
    t = t - (t % SECONDS_PER_MINUTE) + SECONDS_PER_MINUTE

    for _ = 1, MAX_SEARCH_MINUTES do
        local d = os_date('*t', t)
        if parsed.month[d.month]
        and parsed.dom[d.day]
        and parsed.dow[d.wday - 1]
        and parsed.hour[d.hour]
        and parsed.minute[d.min]
        then
            return t
        end

        t = t + SECONDS_PER_MINUTE
    end
end

local jobs = {}
local jobId = 0

local function runDue()
    local now = os_time()

    for id, job in pairs(jobs) do
        if now >= job.nextRun then
            local callback = job.callback
            local ok, err = xpcall(callback, debug_traceback)

            if not ok then
                print(('^1[cron] Error in job %d: %s^7'):format(id, err))
            end

            local nextRun = getNextRun(job.parsed)

            if nextRun then
                job.nextRun = nextRun
            else
                jobs[id] = nil
            end
        end
    end
end

local function tick()
    runDue()
    SetTimeout(MS_PER_MINUTE, tick)
end

local function startTicker()
    local now = os_time()
    local delay = (SECONDS_PER_MINUTE - (now % SECONDS_PER_MINUTE)) * 1000
    SetTimeout(delay, tick)
end

startTicker()

local elib = _G.elib
local cron = {}

---@param expression string Standard 5-field cron expression (minute hour dom month dow)
---@param callback fun() Function to invoke on each scheduled occurrence
---@return integer id Job identifier; pass to `cron.remove` to cancel
function cron.add(expression, callback)
    local parsed = parseCron(expression)
    local nextRun = getNextRun(parsed)

    assert(nextRun, ('Cron expression has no future occurrences: %s'):format(expression))

    jobId = jobId + 1
    jobs[jobId] = { parsed = parsed, callback = callback, nextRun = nextRun }

    return jobId
end

---@param id integer Job ID returned by `cron.add`
function cron.remove(id)
    jobs[id] = nil
end

function cron.clear()
    jobs = {}
end

elib.cron = cron
