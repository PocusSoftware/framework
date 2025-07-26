function CreatePlayerSkills(source)
    local license = GetLicense(source)
    MySQL.insert('INSERT INTO stats (identifier) VALUES (?)', {
        license,
    })
end

AddEventHandler('playerJoining', function(source, oldId)
    if not GetPermanentIdNoAutoInsert(source) then
        CreatePermanentId(source)
        CreatePlayerSkills(source)
        print('Player ' ..
            source ..
            ' has been assigned a permanent ID: ' .. GetPermanentId(source))
    end
end)

AddEventHandler('explosionEvent', function(sender, ev)
    CancelEvent()
    print(GetPlayerName(sender), json.encode(ev))
end)

AddEventHandler('startProjectileEvent', function(sender, data)
    print(data.projectileHash)
    if data.projectileHash == 1742569970 then
        print('Ban player')
    end
end)
