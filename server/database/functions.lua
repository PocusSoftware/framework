local function CreatePermanentId(source)
    local license = GetLicense(source)
    if not license then return end
    local data = MySQL.query.await('SELECT * FROM users WHERE license = ?',
        {
            license,
        })
    if not data or not data[1] then
        MySQL.insert('INSERT INTO users (license) VALUES (?)',
            {
                license,
            })
        return nil
    end
    return data[1].permanent_id
end

local function GetPermanentId(source)
    local id = GetLicense(source)
    if not id then return end
    local data = MySQL.query.await('SELECT * FROM users WHERE license = ?',
        { id })
    if not data or not data[1] then
        return CreatePermanentId(source)
    end
    return data[1].permanent_id
end

local function GetPermanentIdNoAutoInsert(source)
    local id = GetLicense(source)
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
