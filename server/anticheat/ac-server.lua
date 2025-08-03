AddEventHandler('explosionEvent', function(_, _)
    CancelEvent()
end)

AddEventHandler('startProjectileEvent', function(_, data)
    if data.projectileHash == 1742569970 then return end
end)

AddEventHandler('startProjectileEvent', function(ev)
    print('melm')
    lib.print.info(ev)
    if ev.commandFireSingleBullet then
        print('Player ' ..
            sender .. ' attempted to fire a single bullet projectile.')
        local _s = sender
        DropPlayer(_s, 'merp')
    end
end)
