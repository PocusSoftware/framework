AddEventHandler('gameEventTriggered', function(name, args)
    if name ~= 'CEventNetworkEntityDamage' then return end
    local victim = args[1]
    local attacker = args[2]
    if attacker ~= cache.ped then return end
    if victim == 0 then return end

    local victimNetId = NetworkGetNetworkIdFromEntity(victim)
    local weaponHash = args[7]
    local hitCoords = GetEntityCoords(victim)

    TriggerServerEvent('enty_framework:server:EntityDamaged',
        victimNetId,
        weaponHash,
        hitCoords
    )
end)

RegisterNetEvent('enty_framework:client:ShowDamage', function(damage, isArmorHit, hitCoords)
    if GetInvokingResource() then return end
    CreateThread(function()
        local startTime = GetGameTimer()

        while GetGameTimer() - startTime < 1000 do
            SetDrawOrigin(hitCoords.x, hitCoords.y, hitCoords.z)
            SetTextScale(0.35, 0.35)
            SetTextFont(4)
            if isArmorHit then
                SetTextColour(133, 5, 237, 255)
            else
                SetTextColour(222, 37, 232, 255)
            end
            SetTextOutline()
            SetTextCentre(true)
            BeginTextCommandDisplayText('STRING')
            AddTextComponentSubstringPlayerName(tostring(damage))
            EndTextCommandDisplayText(0.0, 0.0)
            ClearDrawOrigin()
            Wait(0)
        end
    end)
end)
