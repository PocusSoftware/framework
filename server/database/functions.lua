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

---@param source string
---@return number|nil
local function CreatePermanentId(source)
    local src = source
    local license = GetLicense(src)
    if not license then return end

    local counter = (GetResourceKvpInt('user:pid_counter') or 0) + 1
    SetResourceKvpInt('user:pid_counter', counter)
    SetResourceKvpInt('user:' .. license .. ':pid', counter)
    SetResourceKvp('pid:' .. counter, license)
    return counter
end

---@param source string
---@return number|nil
local function GetPermanentId(source)
    local src = source
    local license = GetLicense(src)
    if not license then return end

    local pid = GetResourceKvpInt('user:' .. license .. ':pid')
    if not pid or pid == 0 then
        return CreatePermanentId(src)
    end
    return pid
end

---@param source string
---@return number|false|nil
local function GetPermanentIdNoAutoInsert(source)
    local src = source
    local license = GetLicense(src)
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
