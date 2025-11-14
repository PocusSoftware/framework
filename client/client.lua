AddEventHandler('gameEventTriggered', function(name, args)
    print('game event ' .. name .. ' (' .. json.encode(args) .. ')')
end)

RegisterCommand('giveweapon', function(_, args)
    local playerPed = PlayerPedId()
    if not playerPed then return end

    if #args < 1 then
        print('Usage: /giveweapon [weaponName]')
        return
    end

    local weaponName = args[1]
    local weaponHash = GetHashKey(weaponName)

    if IsWeaponValid(weaponHash) then
        GiveWeaponToPed(playerPed, weaponHash, 1000, false, true)
        print(('Weapon %s given to player.'):format(weaponName))
    else
        print(('Invalid weapon name: %s'):format(weaponName))
    end
end, false)
