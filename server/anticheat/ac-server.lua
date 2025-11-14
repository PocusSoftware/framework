print('Im running')

AddEventHandler('explosionEvent', function(_, _)
    CancelEvent()
end)

AddEventHandler('startProjectileEvent', function(sender, data)
    print('startProjectileEvent triggered by ' .. sender)
    -- if data.projectileHash == 1742569970 then return end

    lib.print.info('data:', data)

    print('melm')
    lib.print.info(data)
    if data.commandFireSingleBullet then
        print('Player ' ..
            sender .. ' attempted to fire a single bullet projectile.')
        DropPlayer(sender, 'merp')
    end
end)

AddEventHandler('gameEventTriggered', function(name, args)
    print('game event ' .. name .. ' (' .. json.encode(args) .. ')')
end)
