local dbEvents = elib.require('server.events')

---@param src number
---@param amount number
local function syncClientMoney(src, amount)
    elib.callback.await('pocus_framework:client:updateMoney', src, amount)
end

---@param source number
---@return number
local function getPlayerMoney(source)
    local license = GetLicense(tostring(source))
    local raw = GetResourceKvpString('stats:' .. license)
    if not raw then return 0 end
    local data = json.decode(raw)
    return data and data.money or 0
end

---@param source number
---@param amount number
---@return boolean
local function addPlayerMoney(source, amount)
    local license = GetLicense(tostring(source))
    local raw = GetResourceKvpString('stats:' .. license)
    local data = raw and json.decode(raw) or {}

    local multiplier = dbEvents.getMoneyMultiplier()
    local adjustedAmount = math.floor(amount * multiplier)
    local newAmount = (data.money or 0) + adjustedAmount

    print(('[Money] Adding $%s to player %s (multiplier: %sx)'):format(adjustedAmount, source, multiplier))
    print(('[Money] Player %s new balance: $%s'):format(source, newAmount))

    data.money = newAmount
    SetResourceKvp('stats:' .. license, json.encode(data))
    syncClientMoney(source, newAmount)
    return true
end

---@param source number
---@param amount number
---@return boolean
local function removePlayerMoney(source, amount)
    local license = GetLicense(tostring(source))
    local raw = GetResourceKvpString('stats:' .. license)
    local data = raw and json.decode(raw) or {}
    local current = data.money or 0

    if current < amount then return false end

    local newAmount = current - amount
    data.money = newAmount
    SetResourceKvp('stats:' .. license, json.encode(data))
    syncClientMoney(source, newAmount)
    return true
end

---@param source number
---@param amount number
---@return boolean
local function setPlayerMoney(source, amount)
    local license = GetLicense(tostring(source))
    local raw = GetResourceKvpString('stats:' .. license)
    local data = raw and json.decode(raw) or {}

    data.money = amount
    SetResourceKvp('stats:' .. license, json.encode(data))
    syncClientMoney(source, amount)
    return true
end

return {
    GetPlayerMoney = getPlayerMoney,
    AddPlayerMoney = addPlayerMoney,
    RemovePlayerMoney = removePlayerMoney,
    SetPlayerMoney = setPlayerMoney,
}
