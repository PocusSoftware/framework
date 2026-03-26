local dbEvents = elib.require('server.events')

local QUERY_GET <const> = 'SELECT money FROM stats WHERE identifier = ?'
local QUERY_UPDATE <const> = 'UPDATE stats SET money = ? WHERE identifier = ?'

---@param src number
---@param amount number
local function syncClientMoney(src, amount)
    lib.callback.await('pocus_framework:client:updateMoney', src, false, amount)
end

---@param source number
---@return number
local function getPlayerMoney(source)
    local license = GetLicense(tostring(source))
    local result = MySQL.query.await(QUERY_GET, { license })

    if not result or not result[1] then return 0 end

    return result[1].money
end

---@param source number
---@param amount number
---@return boolean
local function addPlayerMoney(source, amount)
    local license = GetLicense(tostring(source))
    local currentMoney = getPlayerMoney(source)

    local multiplier = dbEvents.getMoneyMultiplier()
    local adjustedAmount = math.floor(amount * multiplier)
    local newAmount = currentMoney + adjustedAmount

    print(('[Money] Adding $%s to player %s (multiplier: %sx)'):format(adjustedAmount, source, multiplier))
    print(('[Money] Player %s new balance: $%s'):format(source, newAmount))

    MySQL.update(QUERY_UPDATE, { newAmount, license })
    syncClientMoney(source, newAmount)
    return true
end

---@param source number
---@param amount number
---@return boolean
local function removePlayerMoney(source, amount)
    local license = GetLicense(tostring(source))
    local currentMoney = getPlayerMoney(source)

    if currentMoney < amount then return false end

    local newAmount = currentMoney - amount

    MySQL.update(QUERY_UPDATE, { newAmount, license })
    syncClientMoney(source, newAmount)
    return true
end

---@param source number
---@param amount number
---@return boolean
local function setPlayerMoney(source, amount)
    local license = GetLicense(tostring(source))

    MySQL.update(QUERY_UPDATE, { amount, license })
    syncClientMoney(source, amount)
    return true
end

return {
    GetPlayerMoney = getPlayerMoney,
    AddPlayerMoney = addPlayerMoney,
    RemovePlayerMoney = removePlayerMoney,
    SetPlayerMoney = setPlayerMoney,
}
