function GetPlayerXP(source)
    local license = GetLicense(source)
    local data = MySQL.query.await('SELECT * FROM stats WHERE identifier = ?',
        {
            license,
        })

    if not data or not data[1] then
        return 0
    end

    return data[1].xp
end

function AddPlayerXP(source, amount)
    local license = GetLicense(source)
    local currentXP = GetPlayerXP(source)
    local newAmount = currentXP + amount

    MySQL.update('UPDATE stats SET xp = ? WHERE identifier = ?', {
        newAmount,
        license,
    })
    return true
end

function RemovePlayerXP(source, amount)
    local license = GetLicense(source)
    local currentXP = GetPlayerXP(source)

    if currentXP < amount then
        return false
    end

    local newAmount = currentXP - amount
    MySQL.update('UPDATE stats SET xp = ? WHERE identifier = ?', {
        newAmount,
        license,
    })
    return true
end

function SetPlayerXP(source, amount)
    local license = GetLicense(source)
    MySQL.update('UPDATE stats SET xp = ? WHERE identifier = ?', {
        amount,
        license,
    })
    return true
end

lib.addCommand('xp', {
    help = 'View your current XP',
}, function(source)
    local money = GetPlayerXP(source)
    lib.notify(source, {
        title = 'XP',
        description = ('You have %s'):format(money),
        type = 'success',
    })
end)
