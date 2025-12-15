local function CreatePermanentId(source)
    local src = source
    local license = GetLicense(src)
    if not license then return end
    local data = MySQL.query.await('SELECT * FROM users WHERE license = ?',
        {
            license,
        })
    if not data or not data[1] then
        local insertResult = MySQL.insert('INSERT INTO users (license) VALUES (?)',
            {
                license,
            })
        return insertResult
    end
    return data[1].permanent_id
end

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

local function GetPermanentIdNoAutoInsert(source)
    local src = source
    local id = GetLicense(src)
    if not id then return end
    local data = MySQL.query.await('SELECT * FROM users WHERE license = ?',
        { id })
    if not data or not data[1] then return false end
    return data[1].permanent_id
end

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
