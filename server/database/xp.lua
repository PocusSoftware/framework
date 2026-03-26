local dbEvents = elib.require('server.events')

local QUERY_GET <const> = 'SELECT xp FROM stats WHERE identifier = ?'
local QUERY_UPDATE <const> = 'UPDATE stats SET xp = ? WHERE identifier = ?'

---@param source number
---@return number
local function getPlayerXP(source)
    local license = GetLicense(tostring(source))
    local result = MySQL.query.await(QUERY_GET, { license })

    if not result or not result[1] then return 0 end

    return result[1].xp
end

---@param source number
---@param amount number
---@return boolean
local function addPlayerXP(source, amount)
    local license = GetLicense(tostring(source))
    local currentXP = getPlayerXP(source)

    local multiplier = dbEvents.getXPMultiplier()
    local adjustedAmount = math.floor(amount * multiplier)
    local newAmount = currentXP + adjustedAmount

    MySQL.update(QUERY_UPDATE, { newAmount, license })
    return true
end

---@param source number
---@param amount number
---@return boolean
local function removePlayerXP(source, amount)
    local license = GetLicense(tostring(source))
    local currentXP = getPlayerXP(source)

    if currentXP < amount then return false end

    local newAmount = currentXP - amount

    MySQL.update(QUERY_UPDATE, { newAmount, license })
    return true
end

---@param source number
---@param amount number
---@return boolean
local function setPlayerXP(source, amount)
    local license = GetLicense(tostring(source))

    MySQL.update(QUERY_UPDATE, { amount, license })
    return true
end

return {
    GetPlayerXP = getPlayerXP,
    AddPlayerXP = addPlayerXP,
    RemovePlayerXP = removePlayerXP,
    SetPlayerXP = setPlayerXP,
}
