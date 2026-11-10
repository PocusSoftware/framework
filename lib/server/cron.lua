local SetTimeout = SetTimeout
local os_time = os.time
local os_date = os.date
local xpcall = xpcall
local debug_traceback = debug.traceback

local MAX_SEARCH_DAYS <const> = 366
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

---@param date table
---@param day integer
---@param hour integer
---@param min integer
---@return integer
local function mktime(date, day, hour, min)
    return os_time({
        year = date.year,
        month = date.month,
        day = day,
        hour = hour,
        min = min,
        sec = 0,
    })
end

---@param parsed table
---@param t integer
---@return integer|nil
local function findNextMinuteInDay(parsed, t)
    local start = os_date('*t', t) --[[@as table]]

    for hour = start.hour, 23 do
        local minLo = hour == start.hour and start.min or 0
        for min = minLo, 59 do
            if parsed.hour[hour] and parsed.minute[min] then
                local candidate = mktime(start, start.day, hour, min)
                local actual = os_date('*t', candidate)
                if actual.hour == hour and actual.min == min then
                    return candidate
                end
            end
        end
    end
end

---@param parsed table
---@param from integer?
---@return integer|nil
local function getNextRun(parsed, from)
    local t = from or os_time()
    t = t - (t % SECONDS_PER_MINUTE) + SECONDS_PER_MINUTE

    for _ = 1, MAX_SEARCH_DAYS do
        local d = os_date('*t', t)

        if not parsed.month[d.month] then
            t = os_time({
                year = d.year,
                month = d.month + 1,
                day = 1,
                hour = 0,
                min = 0,
                sec = 0,
            })
        elseif not (parsed.dom[d.day] and parsed.dow[d.wday - 1]) then
            t = os_time({
                year = d.year,
                month = d.month,
                day = d.day + 1,
                hour = 0,
                min = 0,
                sec = 0,
            })
        else
            local match = findNextMinuteInDay(parsed, t)
            if match then return match end
            t = os_time({
                year = d.year,
                month = d.month,
                day = d.day + 1,
                hour = 0,
                min = 0,
                sec = 0,
            })
        end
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
                Citizen.Trace(('^1[cron] Error in job %d: %s^7\n'):format(id, err))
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

local lib = _G.lib
local cron = {}

---@param expression string
---@param callback fun()
---@return integer
function cron.add(expression, callback)
    local parsed = parseCron(expression)
    local nextRun = getNextRun(parsed)

    assert(nextRun, ('Cron expression has no future occurrences: %s'):format(expression))

    jobId += 1
    jobs[jobId] = { parsed = parsed, callback = callback, nextRun = nextRun }

    return jobId
end

---@param id integer
function cron.remove(id)
    jobs[id] = nil
end

function cron.clear()
    jobs = {}
end

lib.cron = cron
