local dbEvents = require('server.events')
local stats = require('server.database.stats')

---@param src integer
---@param amount number
local function syncClientMoney(src, amount)
    lib.emitClient(src, lib.CLIENT_EVENT.MONEY_UPDATED, { money = amount })
end

---@param source integer
---@return number
local function getPlayerMoney(source)
    local license = GetLicense(tostring(source))
    local data = stats.getStats(license)
    return data.money or 0
end

---@param source integer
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

---@param source integer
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

---@param source integer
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
