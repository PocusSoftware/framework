local dbEvents = elib.require('server.events')
local stats = elib.require('server.database.stats')

---@param source number
---@return number
local function getPlayerXP(source)
    local license = GetLicense(tostring(source))
    local data = stats.getStats(license)
    return data.xp or 0
end

---@param source number
---@param amount number
---@return boolean
local function addPlayerXP(source, amount)
    local license = GetLicense(tostring(source))
    local data = stats.getStats(license)

    local multiplier = dbEvents.getXPMultiplier()
    local adjustedAmount = math.floor(amount * multiplier)
    data.xp = (data.xp or 0) + adjustedAmount

    stats.saveStats(license)
    return true
end

---@param source number
---@param amount number
---@return boolean
local function removePlayerXP(source, amount)
    local license = GetLicense(tostring(source))
    local data = stats.getStats(license)
    local current = data.xp or 0

    if current < amount then return false end

    data.xp = current - amount
    stats.saveStats(license)
    return true
end

---@param source number
---@param amount number
---@return boolean
local function setPlayerXP(source, amount)
    local license = GetLicense(tostring(source))
    local data = stats.getStats(license)

    data.xp = amount
    stats.saveStats(license)
    return true
end

return {
    GetPlayerXP = getPlayerXP,
    AddPlayerXP = addPlayerXP,
    RemovePlayerXP = removePlayerXP,
    SetPlayerXP = setPlayerXP,
}
