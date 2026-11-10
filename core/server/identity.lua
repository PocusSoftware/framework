local GetPlayerIdentifierByType = GetPlayerIdentifierByType
local GetResourceKvpInt = GetResourceKvpInt
local GetResourceKvpString = GetResourceKvpString
local SetResourceKvpIntNoSync = SetResourceKvpIntNoSync
local SetResourceKvpNoSync = SetResourceKvpNoSync
local FlushResourceKvp = FlushResourceKvp
local tostring = tostring
local tonumber = tonumber

---@type table<string, string>
local licenseCache = {}

---@type table<string, integer>
local licenseToSource = {}

---@type table<string, integer>
local permIdCache = {}

---@type integer
local pidCounter = 0

---@param source string|number
---@return string|nil
local function getLicense(source)
    local key = tostring(source)
    local license = licenseCache[key]
    if license then return license end

    license = GetPlayerIdentifierByType(key, 'license')
    if license then
        licenseCache[key] = license
    end

    return license
end

---@param source string|integer
local function track(source)
    local license = getLicense(source)
    if license then
        licenseToSource[license] = tonumber(source) --[[@as integer]]
    end
end

---@param license string|nil
---@return integer|false
local function getSource(license)
    if not license then return false end
    return licenseToSource[license] or false
end

---@return integer
local function getPidCounter()
    if pidCounter > 0 then return pidCounter end
    pidCounter = GetResourceKvpInt('pidCounter') or 0
    return pidCounter
end

---@param license string
---@return integer
local function createPermanentId(license)
    pidCounter = getPidCounter() + 1
    SetResourceKvpIntNoSync('pidCounter', pidCounter)
    SetResourceKvpIntNoSync('user:' .. license .. ':pid', pidCounter)
    SetResourceKvpNoSync('pid:' .. pidCounter, license)
    FlushResourceKvp()
    return pidCounter
end

---@param source string|integer
---@return integer|nil pid
---@return boolean created
local function ensurePermanentId(source)
    local key = tostring(source)
    local cached = permIdCache[key]
    if cached then return cached, false end

    local license = getLicense(key)
    if not license then return nil, false end

    local created = false
    local pid = GetResourceKvpInt('user:' .. license .. ':pid')
    if not pid or pid == 0 then
        pid = createPermanentId(license)
        created = true
    end

    permIdCache[key] = pid
    return pid, created
end

---@param source string|integer
---@return integer|nil
local function getPermanentId(source)
    return (ensurePermanentId(source))
end

---@param id integer
---@return integer|false|nil
local function getSourceFromPermanentId(id)
    local license = GetResourceKvpString('pid:' .. id)
    if not license then return end
    return getSource(license)
end

---@param source string|integer
local function forget(source)
    local key = tostring(source)
    local license = getLicense(key)
    if license then
        licenseToSource[license] = nil
    end
    permIdCache[key] = nil
    licenseCache[key] = nil
end

return {
    getLicense = getLicense,
    track = track,
    getSource = getSource,
    ensurePermanentId = ensurePermanentId,
    getPermanentId = getPermanentId,
    getSourceFromPermanentId = getSourceFromPermanentId,
    forget = forget,
}
