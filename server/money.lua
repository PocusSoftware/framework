function GetPlayerMoney(source)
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

function AddPlayerMoney(source, amount)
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

function RemovePlayerMoney(source, amount)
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

function SetPlayerMoney(source, amount)
    local license = GetLicense(source)
    MySQL.update('UPDATE stats SET money = ? WHERE identifier = ?', {
        amount,
        license,
    })

    lib.callback.await('enty_framework:updateMoney', source, false, amount)
    return true
end

lib.callback.register('enty_framework:getPlayerMoney', function(source)
    return GetPlayerMoney(source)
end)

lib.addCommand('money', {
    help = 'View your money',
}, function(source)
    local money = GetPlayerMoney(source)
    lib.notify(source, {
        title = 'Money',
        description = ('You have $%s'):format(money),
        type = 'success',
    })
end)

lib.addCommand('givemoney', {
    help = 'Give yourself money for testing',
    restricted = 'group.admin',
}, function(source)
    AddPlayerMoney(source, 10000)
    local money = GetPlayerMoney(source)
    lib.notify(source, {
        title = 'Money Added',
        description = ('You now have $%s'):format(money),
        type = 'success',
    })
end)
