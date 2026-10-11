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

---@type table<string, integer>
local permIdCache = {}

---@param source string|integer
local function OnPlayerDropped(source)
    permIdCache[tostring(source)] = nil
end

---@type integer
local pidCounter = 0

local function getPidCounter()
    if pidCounter > 0 then return pidCounter end
    pidCounter = GetResourceKvpInt('pidCounter') or 0
    return pidCounter
end

---@param source string|integer
---@return integer|nil
local function CreatePermanentId(source)
    local license = GetLicense(source)
    if not license then return end

    pidCounter = getPidCounter() + 1
    SetResourceKvpIntNoSync('pidCounter', pidCounter)
    SetResourceKvpIntNoSync('user:' .. license .. ':pid', pidCounter)
    SetResourceKvpNoSync('pid:' .. pidCounter, license)
    FlushResourceKvp()
    return pidCounter
end

---@param source string|integer
---@return integer|nil
local function GetPermanentId(source)
    local cacheKey = tostring(source)
    local cached = permIdCache[cacheKey]
    if cached then return cached end

    local license = GetLicense(source)
    if not license then return end

    ---@type integer|nil
    local pid = GetResourceKvpInt('user:' .. license .. ':pid')
    if not pid or pid == 0 then
        pid = CreatePermanentId(source)
    end

    if pid then
        permIdCache[cacheKey] = pid
    end

    return pid
end

---@param source string|integer
---@return integer|false|nil
local function GetPermanentIdNoAutoInsert(source)
    local license = GetLicense(source)
    if not license then return end

    local pid = GetResourceKvpInt('user:' .. license .. ':pid')
    if not pid or pid == 0 then return false end
    return pid
end

---@param id integer
---@return integer|false|nil
local function GetSourceFromPermanentId(id)
    local license = GetResourceKvpString('pid:' .. id)
    if not license then return end
    return GetPlayerByIdentifier(license)
end

return {
    scheduleFlush = scheduleFlush,
    iterateKvp = iterateKvp,
    CreatePermanentId = CreatePermanentId,
    GetPermanentId = GetPermanentId,
    GetPermanentIdNoAutoInsert = GetPermanentIdNoAutoInsert,
    GetSourceFromPermanentId = GetSourceFromPermanentId,
    OnPlayerDropped = OnPlayerDropped,
}
