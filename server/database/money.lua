local function GetPlayerMoney(source)
    local license = GetLicense(source)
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
    local license = GetLicense(source)
    local currentMoney = GetPlayerMoney(source)
    local newAmount = currentMoney + amount

    MySQL.update('UPDATE stats SET money = ? WHERE identifier = ?', {
        newAmount,
        license,
    })

    lib.callback.await('enty_framework:updateMoney', source, false, newAmount)
    return true
end

local function RemovePlayerMoney(source, amount)
    local license = GetLicense(source)
    local currentMoney = GetPlayerMoney(source)

    if currentMoney < amount then
        return false
    end

    local newAmount = currentMoney - amount
    MySQL.update('UPDATE stats SET money = ? WHERE identifier = ?', {
        newAmount,
        license,
    })

    lib.callback.await('enty_framework:updateMoney', source, false, newAmount)
    return true
end

local function SetPlayerMoney(source, amount)
    local license = GetLicense(source)
    MySQL.update('UPDATE stats SET money = ? WHERE identifier = ?', {
        amount,
        license,
    })

    lib.callback.await('enty_framework:updateMoney', source, false, amount)
    return true
end

return {
    GetPlayerMoney = GetPlayerMoney,
    AddPlayerMoney = AddPlayerMoney,
    RemovePlayerMoney = RemovePlayerMoney,
    SetPlayerMoney = SetPlayerMoney,
}
