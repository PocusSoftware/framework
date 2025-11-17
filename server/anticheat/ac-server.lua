AddEventHandler('explosionEvent', function(_, _)
    CancelEvent()
end)

AddEventHandler('startProjectileEvent', function(sender, data)
    print('startProjectileEvent triggered by ' .. sender)

    if data.commandFireSingleBullet then
        print('Player ' ..
            sender .. ' attempted to fire a single bullet projectile.')
    end
end)

AddEventHandler('weaponDamageEvent', function(source, data)
    if data.weaponType == 911657153 then
        CancelEvent()
        print('Taze damage attempt blocked from player ' .. source)
    end
end)

AddEventHandler('gameEventTriggered', function(name, args)
    print('game event ' .. name .. ' (' .. json.encode(args) .. ')')
end)
