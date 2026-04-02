local dbEvents = elib.require('server.events')
local stats = elib.require('server.database.stats')

---@param src number
---@param amount number
local function syncClientMoney(src, amount)
    elib.callback.await('pocus_framework:client:updateMoney', src, amount)
end

---@param source number
---@return number
local function getPlayerMoney(source)
    local license = GetLicense(tostring(source))
    local data = stats.getStats(license)
    return data.money or 0
end

---@param source number
---@param amount number
---@return boolean
local function addPlayerMoney(source, amount)
    local license = GetLicense(tostring(source))
    local data = stats.getStats(license)

    local multiplier = dbEvents.getMoneyMultiplier()
    local adjustedAmount = math.floor(amount * multiplier)
    local newAmount = (data.money or 0) + adjustedAmount

    print(('[Money] Adding $%s to player %s (multiplier: %sx)'):format(adjustedAmount, source, multiplier))
    print(('[Money] Player %s new balance: $%s'):format(source, newAmount))

    data.money = newAmount
    stats.saveStats(license)
    syncClientMoney(source, newAmount)
    return true
end

---@param source number
---@param amount number
---@return boolean
local function removePlayerMoney(source, amount)
    local license = GetLicense(tostring(source))
    local data = stats.getStats(license)
    local current = data.money or 0

    if current < amount then return false end

    data.money = current - amount
    stats.saveStats(license)
    syncClientMoney(source, data.money)
    return true
end

---@param source number
---@param amount number
---@return boolean
local function setPlayerMoney(source, amount)
    local license = GetLicense(tostring(source))
    local data = stats.getStats(license)

    data.money = amount
    stats.saveStats(license)
    syncClientMoney(source, amount)
    return true
end

return {
    GetPlayerMoney = getPlayerMoney,
    AddPlayerMoney = addPlayerMoney,
    RemovePlayerMoney = removePlayerMoney,
    SetPlayerMoney = setPlayerMoney,
}
