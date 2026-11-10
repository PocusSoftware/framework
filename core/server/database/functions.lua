local FlushResourceKvp = FlushResourceKvp
local SetTimeout = SetTimeout

local flushScheduled = false

local function scheduleFlush()
    if flushScheduled then return end
    flushScheduled = true

    SetTimeout(0, function()
        flushScheduled = false
        FlushResourceKvp()
    end)
end

---@param prefix string
---@param callback fun(key: string, data: table)
local function iterateKvp(prefix, callback)
    local handle = StartFindKvp(prefix)
    if handle == -1 then return end
    repeat
        local key = FindKvp(handle)
        if key then
            local raw = GetResourceKvpString(key)
            if raw then
                local data = json.decode(raw)
                if data then callback(key, data) end
            end
        end
    until not key
    EndFindKvp(handle)
end

return {
    scheduleFlush = scheduleFlush,
    iterateKvp = iterateKvp,
}
