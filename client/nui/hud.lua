---@param money integer
local function UpdateMoneyDisplay(money)
    SetMultiplayerBankCash()
    -- SetMultiplayerWalletCash()

    StatSetInt('BANK_BALANCE', money or 0, true)
    -- StatSetInt('MP0_WALLET_BALANCE', money or 0, true)
end

elib.callback.register('pocus_framework:client:updateMoney', function(money)
    UpdateMoneyDisplay(money)
end)

AddEventHandler('pocus_framework:client:playerSpawned', function()
    local money = elib.callback.await('pocus_framework:server:getPlayerMoney')
    printn('Player spawned with money: ' .. tostring(money))
    if money then
        printn('Updating money display on spawn.')
        UpdateMoneyDisplay(money)
    end
end)
