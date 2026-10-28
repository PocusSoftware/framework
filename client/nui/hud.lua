-- TEMP: this is a Temporary implementation to test the Money System, will replaced with a proper #nui

---@type string?
local activeWallet

---@param money integer
local function UpdateMoneyDisplay(money)
    SetMultiplayerBankCash()

    StatSetInt('BANK_BALANCE', money or 0, true)
end

lib.onClient(lib.CLIENT_EVENT.WALLET_CHANGED, function(payload)
    activeWallet = payload.wallet

    if activeWallet then
        UpdateMoneyDisplay(payload.money)
    else
        RemoveMultiplayerBankCash()
    end
end)

lib.onClient(lib.CLIENT_EVENT.MONEY_UPDATED, function(payload)
    if payload.wallet ~= activeWallet then return end

    UpdateMoneyDisplay(payload.money)
end)

lib.onClient(lib.CLIENT_EVENT.XP_UPDATED, function(payload)
    lib.cache.set('progression', payload)
end)
