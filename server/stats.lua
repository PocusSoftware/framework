function AddPlayerDeath(source)
    local license = GetLicense(source)
    local data = MySQL.query.await('SELECT * FROM stats WHERE identifier = ?', {
        license,
    })

    if not data or not data[1] then
        MySQL.insert(
            'INSERT INTO stats (identifier, name, deaths) VALUES (?, ?, ?)', {
                license,
                GetPlayerName(source),
                1,
            })
        return
    end

    MySQL.update('UPDATE stats SET deaths = ? WHERE identifier = ?', {
        data[1].deaths + 1,
        license,
    })
end

function AddPlayerKill(source)
    local license = GetLicense(source)
    local data = MySQL.query.await('SELECT * FROM stats WHERE identifier = ?', {
        license,
    })

    if not data or not data[1] then
        MySQL.insert(
            'INSERT INTO stats (identifier, name, kills) VALUES (?, ?, ?)', {
                license,
                GetPlayerName(source),
                1,
            })
        return
    end

    MySQL.update('UPDATE stats SET kills = ? WHERE identifier = ?', {
        data[1].kills + 1,
        license,
    })
end

lib.addCommand('stats', {
    help = 'View your stats',
}, function(source, args, rawCommand)
    local license = GetLicense(source)
    local data = MySQL.query.await('SELECT * FROM stats WHERE identifier = ?', {
        license,
    })

    if not data or not data[1] then
        lib.notify(source, {
            title = 'Stats',
            description = 'No stats found',
            type = 'error',
        })
        return
    end

    lib.notify(source, {
        title = 'Stats',
        description = ('Kills: %s | Deaths: %s'):format(data[1].kills,
            data[1].deaths),
        type = 'success',
    })
end)
