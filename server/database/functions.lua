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

---@type integer
local pidCounter = 0

---@return integer
local function getPidCounter()
    if pidCounter > 0 then return pidCounter end
    local max = 0
    local handle = StartFindKvp('pid:')
    if handle ~= -1 then
        repeat
            local key = FindKvp(handle)
            if key then
                local n = tonumber(key:sub(#'pid:' + 1))
                if n and n > max then max = math.floor(n) end
            end
        until not key
        EndFindKvp(handle)
    end
    pidCounter = max
    return pidCounter
end

---@param source string
---@return integer|nil
local function CreatePermanentId(source)
    local license = GetLicense(source)
    if not license then return end

    pidCounter = getPidCounter() + 1
    SetResourceKvpIntNoSync('user:' .. license .. ':pid', pidCounter)
    SetResourceKvpNoSync('pid:' .. pidCounter, license)
    FlushResourceKvp()
    return pidCounter
end

---@param source string
---@return number|nil
local function GetPermanentId(source)
    local license = GetLicense(source)
    if not license then return end

    local pid = GetResourceKvpInt('user:' .. license .. ':pid')
    if not pid or pid == 0 then
        return CreatePermanentId(source)
    end
    return pid
end

---@param source string
---@return number|false|nil
local function GetPermanentIdNoAutoInsert(source)
    local license = GetLicense(source)
    if not license then return end

    local pid = GetResourceKvpInt('user:' .. license .. ':pid')
    if not pid or pid == 0 then return false end
    return pid
end

---@param id number
---@return number|false|nil
local function GetSourceFromPermanentId(id)
    local license = GetResourceKvpString('pid:' .. id)
    if not license then return end
    return GetPlayerByIdentifier(license)
end

return {
    iterateKvp = iterateKvp,
    CreatePermanentId = CreatePermanentId,
    GetPermanentId = GetPermanentId,
    GetPermanentIdNoAutoInsert = GetPermanentIdNoAutoInsert,
    GetSourceFromPermanentId = GetSourceFromPermanentId,
}
