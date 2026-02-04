local dbEvents = lib.require('server.events')

local function GetPlayerMoney(source)
    local src = source
    local license = GetLicense(src)
    local money = MySQL.query.await('SELECT * FROM stats WHERE identifier = ?',
        {
            license,
        })

    if not money or not money[1] then
        return 0
    end

    return money[1].money
end

local function AddPlayerMoney(source, amount)
    local src = source
    local license = GetLicense(src)
    local currentMoney = GetPlayerMoney(src)

    local multiplier = dbEvents.GetMoneyMultiplier()
    local adjustedAmount = math.floor(amount * multiplier)
    print(('[Money] Adding $%s to player %s (multiplier: %sx)'):format(adjustedAmount, src, multiplier))
    local newAmount = currentMoney + adjustedAmount
    print(('[Money] Player %s new balance: $%s'):format(src, newAmount))
    MySQL.update('UPDATE stats SET money = ? WHERE identifier = ?', {
        newAmount,
        license,
    })

    lib.callback.await('enty_framework:client:updateMoney', source, false, newAmount)
    return true
end

local function RemovePlayerMoney(source, amount)
    local src = source
    local license = GetLicense(src)
    local currentMoney = GetPlayerMoney(src)

    if currentMoney < amount then
        return false
    end

    local newAmount = currentMoney - amount
    MySQL.update('UPDATE stats SET money = ? WHERE identifier = ?', {
        newAmount,
        license,
    })

    lib.callback.await('enty_framework:client:updateMoney', src, false, newAmount)
    return true
end

local function SetPlayerMoney(source, amount)
    local src = source
    local license = GetLicense(src)
    MySQL.update('UPDATE stats SET money = ? WHERE identifier = ?', {
        amount,
        license,
    })

    lib.callback.await('enty_framework:client:updateMoney', src, false, amount)
    return true
end

return {
    GetPlayerMoney = GetPlayerMoney,
    AddPlayerMoney = AddPlayerMoney,
    RemovePlayerMoney = RemovePlayerMoney,
    SetPlayerMoney = SetPlayerMoney,
}
