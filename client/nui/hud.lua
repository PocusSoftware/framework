---@param money integer
local function UpdateMoneyDisplay(money)
    SetMultiplayerBankCash()
    -- SetMultiplayerWalletCash()

    StatSetInt('BANK_BALANCE', money or 0, true)
    -- StatSetInt('MP0_WALLET_BALANCE', money or 0, true)
end

lib.callback.register('pocus_framework:client:updateMoney', function(money)
    UpdateMoneyDisplay(money)
end)

lib.onCache('spawned', function(spawned)
    if not spawned then return end

    local money = lib.callback.await('pocus_framework:server:getPlayerMoney')
    print('Player spawned with money: ' .. tostring(money))
    if money then
        print('Updating money display on spawn.')
        UpdateMoneyDisplay(money)
    end
end)
