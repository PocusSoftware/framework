local hitEntities = {}

AddEventHandler('gameEventTriggered', function(name, args)
    if name == 'CEventNetworkEntityDamage' then
        local victim = args[1]
        local attacker = args[2]
        if attacker == PlayerPedId() then
            if victim ~= 0 then
                local maxHealth = GetEntityMaxHealth(victim)

                if not hitEntities[victim] then
                    hitEntities[victim] = {
                        health = GetEntityHealth(victim),
                        armor = GetPedArmour(victim),
                        time = GetGameTimer(),
                    }
                end

                local currentHealth = GetEntityHealth(victim)
                local currentArmor = GetPedArmour(victim)
                local damage = maxHealth - currentHealth
                local isArmorHit = false

                if hitEntities[victim] then
                    if currentArmor < hitEntities[victim].armor then
                        damage = hitEntities[victim].armor - currentArmor
                        isArmorHit = true
                    else
                        damage = hitEntities[victim].health - currentHealth
                    end
                    if GetGameTimer() - hitEntities[victim].time > 30000 then
                        hitEntities[victim] = nil
                    end
                end
                if not damage or damage == 0 then
                    damage = maxHealth - currentHealth
                end

                hitEntities[victim] = {
                    health = currentHealth,
                    armor = currentArmor,
                    time = GetGameTimer(),
                }

                if GetEntityHealth(victim) <= 0 then
                    hitEntities[victim] = nil
                    TriggerServerEvent('enty_framework:server:PlayerDead',
                        GetPlayerServerId(NetworkGetPlayerIndexFromPed(attacker)),
                        GetPlayerServerId(NetworkGetPlayerIndexFromPed(victim))
                    )
                end

                local hitCoords = GetEntityCoords(victim)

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
            end
        end
    end
end)

RegisterNetEvent('enty_framework:client:KillFeed',
    function(
        victim,
        attacker)
        SendReactMessage('addKill', {
            victim = victim,
            killer = attacker,
        })
    end)
