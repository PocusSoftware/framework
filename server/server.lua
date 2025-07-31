function CreatePlayerSkills(source)
    local license = GetLicense(source)
    MySQL.insert('INSERT INTO stats (identifier, name) VALUES (?, ?)', {
        license,
        GetPlayerName(source),
    })
end

AddEventHandler('playerJoining', function(source, _)
    if not GetPermanentIdNoAutoInsert(source) then
        CreatePermanentId(source)
        CreatePlayerSkills(source)
        print('Player ' ..
            source ..
            ' has been assigned a permanent ID: ' .. GetPermanentId(source))
    end
end)

AddEventHandler('explosionEvent', function(_, _)
    CancelEvent()
end)

AddEventHandler('startProjectileEvent', function(_, data)
    if data.projectileHash == 1742569970 then return end
end)
