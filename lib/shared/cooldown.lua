local GetGameTimer = GetGameTimer
local lib = _G.lib

---@alias CooldownKey string|integer

---@class Cooldown
---@field duration integer
---@field times table<CooldownKey, integer>
---@field groups table<CooldownKey, table<CooldownKey, integer>>
local Cooldown = {}
Cooldown.__index = Cooldown

---@param duration integer Milliseconds
---@return Cooldown
function lib.cooldown(duration)
    assert(duration >= 0 and duration <= 0x7fffffff, 'cooldown duration must be between 0 and 2147483647 ms')
    return setmetatable({ duration = duration, times = {}, groups = {} }, Cooldown)
end

---@param self Cooldown
---@param key CooldownKey
---@param action? CooldownKey
---@param now integer
---@return integer
local function remaining(self, key, action, now)
    ---@type integer?
    local last
    if action == nil then
        last = self.times[key]
    else
        local group = self.groups[key]
        last = group and group[action]
    end
    if last == nil then return 0 end

    local left = self.duration - ((now - last) & 0xffffffff)
    return left > 0 and left or 0
end

---@param key CooldownKey
---@param action? CooldownKey
---@return integer ms
---@return integer checkedAt
function Cooldown:remaining(key, action)
    local now = GetGameTimer()
    return remaining(self, key, action, now), now
end

---@param key CooldownKey
---@param action? CooldownKey
---@return boolean
function Cooldown:ready(key, action)
    return remaining(self, key, action, GetGameTimer()) == 0
end

---Consume only if ready. Pass checkedAt to count progress time on success.
---@param key CooldownKey
---@param action? CooldownKey
---@param checkedAt? integer
---@return boolean
function Cooldown:use(key, action, checkedAt)
    local now = GetGameTimer()
    if remaining(self, key, action, now) > 0 then return false end
    local startedAt = checkedAt or now

    if action == nil then
        self.times[key] = startedAt
    else
        local group = self.groups[key]
        if not group then
            group = {}
            self.groups[key] = group
        end
        group[action] = startedAt
    end
    return true
end

---@param key CooldownKey
---@param action? CooldownKey
function Cooldown:reset(key, action)
    if action == nil then
        self.times[key] = nil
    else
        local group = self.groups[key]
        if group then group[action] = nil end
    end
end

---Forget all cooldowns for a key, including every action.
---@param key CooldownKey
function Cooldown:clear(key)
    self.times[key] = nil
    self.groups[key] = nil
end

if lib.isServer then
    ---@param limit integer
    ---@return fun(src: integer):boolean
    function lib.requestBudget(limit)
        ---@type table<integer, {since:integer,count:integer}>
        local windows = {}
        AddEventHandler('playerDropped', function()
            windows[source] = nil
        end)
        return function(src)
            if math.type(src) ~= 'integer' or src <= 0 then return false end
            local now = GetGameTimer()
            local window = windows[src]
            if not window or ((now - window.since) & 0xffffffff) >= 1000 then
                windows[src] = { since = now, count = 1 }
                return true
            end
            if window.count >= limit then return false end
            window.count = window.count + 1
            return true
        end
    end
end
