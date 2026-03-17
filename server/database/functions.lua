---@param source string
---@return number|nil
local function CreatePermanentId(source)
    local src = source
    local license = GetLicense(src)
    if not license then return end
    local data = MySQL.query.await('SELECT * FROM users WHERE license = ?',
        {
            license,
        })
    if not data or not data[1] then
        local insertResult = MySQL.insert('INSERT IGNORE INTO users (license) VALUES (?)',
            {
                license,
            })

        if insertResult == 0 then
            local retryData = MySQL.query.await('SELECT * FROM users WHERE license = ?', { license })
            if retryData and retryData[1] then
                return retryData[1].permanent_id
            end
        end
        return insertResult
    end
    return data[1].permanent_id
end

---@param source string
---@return number|nil
local function GetPermanentId(source)
    local src = source
    local id = GetLicense(src)
    if not id then return end
    local data = MySQL.query.await('SELECT * FROM users WHERE license = ?',
        { id })
    if not data or not data[1] then
        return CreatePermanentId(src)
    end
    return data[1].permanent_id
end

---@param source string
---@return number|false|nil
local function GetPermanentIdNoAutoInsert(source)
    local src = source
    local id = GetLicense(src)
    if not id then return end
    local data = MySQL.query.await('SELECT * FROM users WHERE license = ?',
        { id })
    if not data or not data[1] then return false end
    return data[1].permanent_id
end

---@param id number
---@return number|false|nil
local function GetSourceFromPermanentId(id)
    local data = MySQL.single.await('SELECT license FROM users WHERE permanent_id = ?', { id })
    if not data then return end
    return GetPlayerByIdentifier(data.license)
end

return {
    CreatePermanentId = CreatePermanentId,
    GetPermanentId = GetPermanentId,
    GetPermanentIdNoAutoInsert = GetPermanentIdNoAutoInsert,
    GetSourceFromPermanentId = GetSourceFromPermanentId,
}
