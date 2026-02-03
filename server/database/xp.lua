local dbEvents = lib.require('server.events')

local function GetPlayerXP(source)
    local src = source
    local license = GetLicense(src)
    local data = MySQL.query.await('SELECT * FROM stats WHERE identifier = ?',
        {
            license,
        })

    if not data or not data[1] then
        return 0
    end

    return data[1].xp
end

local function AddPlayerXP(source, amount)
    local src = source
    local license = GetLicense(src)
    local currentXP = GetPlayerXP(src)

    local multiplier = dbEvents.GetXPMultiplier()
    local adjustedAmount = math.floor(amount * multiplier)
    local newAmount = currentXP + adjustedAmount

    MySQL.update('UPDATE stats SET xp = ? WHERE identifier = ?', {
        newAmount,
        license,
    })
    return true
end

local function RemovePlayerXP(source, amount)
    local src = source
    local license = GetLicense(src)
    local currentXP = GetPlayerXP(src)

    if currentXP < amount then
        return false
    end

    local newAmount = currentXP - amount
    MySQL.update('UPDATE stats SET xp = ? WHERE identifier = ?', {
        newAmount,
        license,
    })
    return true
end

local function SetPlayerXP(source, amount)
    local src = source
    local license = GetLicense(src)
    MySQL.update('UPDATE stats SET xp = ? WHERE identifier = ?', {
        amount,
        license,
    })
    return true
end

return {
    GetPlayerXP = GetPlayerXP,
    AddPlayerXP = AddPlayerXP,
    RemovePlayerXP = RemovePlayerXP,
    SetPlayerXP = SetPlayerXP,
}
