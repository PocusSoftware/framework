AddEventHandler('explosionEvent', function(_, _)
    CancelEvent()
end)

AddEventHandler('startProjectileEvent', function(_, data)
    if data.projectileHash == 1742569970 then return end
end)
