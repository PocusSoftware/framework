local config = require('addons.economy.config.server')
local stats = require('addons.economy.server.database.stats')

local getLicense = core.db.getLicense

local ECONOMIES <const> = config.Economies

---@param wallet string
---@return boolean
local function isEconomy(wallet)
    return ECONOMIES[wallet] ~= nil
end

---@param src integer
---@param wallet string
---@param amount number
local function syncClientMoney(src, wallet, amount)
    lib.emitClient(src, lib.CLIENT_EVENT.MONEY_UPDATED, { wallet = wallet, money = amount })
end

---@param source integer
---@param wallet string
---@return table<string, number>? wallets, string? license
local function getWallets(source, wallet)
    if not isEconomy(wallet) then return end

    local license = getLicense(source)
    if not license then return end

    return stats.getStats(license).wallets, license
end

---@param wallets table
---@param wallet string
---@return number
local function balanceOf(wallets, wallet)
    return wallets[wallet] or ECONOMIES[wallet].startingMoney
end

---@param source integer
---@param wallet string
---@return number? nil when the wallet does not exist
local function getPlayerMoney(source, wallet)
    local wallets = getWallets(source, wallet)
    if not wallets then return end

    return balanceOf(wallets, wallet)
end

---@param source integer
---@param wallet string
---@param amount number
---@return boolean
local function setPlayerMoney(source, wallet, amount)
    local wallets, license = getWallets(source, wallet)
    if not wallets or not license then return false end

    wallets[wallet] = amount
    stats.saveStats(license)
    syncClientMoney(source, wallet, amount)
    return true
end

---@param source integer
---@param wallet string
---@param amount number
---@return boolean
local function addPlayerMoney(source, wallet, amount)
    local wallets = getWallets(source, wallet)
    if not wallets then return false end

    return setPlayerMoney(source, wallet, balanceOf(wallets, wallet) + math.floor(amount))
end

---@param source integer
---@param wallet string
---@param amount number
---@return boolean
local function removePlayerMoney(source, wallet, amount)
    local wallets = getWallets(source, wallet)
    if not wallets then return false end

    local current = balanceOf(wallets, wallet)
    if current < amount then return false end

    return setPlayerMoney(source, wallet, current - amount)
end

return {
    IsEconomy = isEconomy,
    GetPlayerMoney = getPlayerMoney,
    AddPlayerMoney = addPlayerMoney,
    RemovePlayerMoney = removePlayerMoney,
    SetPlayerMoney = setPlayerMoney,
}
