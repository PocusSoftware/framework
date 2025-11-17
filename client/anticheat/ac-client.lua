AddEventHandler('onClientResourceStop', function(resourceName)
    if resourceName == cache.resource then
        print('Resource stopping.')
    end
end)

RegisterCommand('fire', function()
    StartEntityFire(PlayerPedId())
end, false)

AddEventHandler('gameEventTriggered', function(name, args)
    if name == 'CEventNetworkEntityDamage' then
        local victim = args[1]
        local weaponHash = args[7]
        if weaponHash == -842959696 then
            print('Fire damage detected')
            print('FireDamage', 'FireDamage', 'BypassClient')
            StopEntityFire(victim)
        end
    end
end)

CreateThread(function()
    while true do
        if IsPedInAnyVehicle(PlayerPedId(), false) or IsPedFalling(PlayerPedId()) then
            SetPedCanRagdoll(PlayerPedId(), true)
            Wait(10000)
        else
            SetPedCanRagdoll(PlayerPedId(), false)
        end
        Wait(100)
    end
end)

local function AntiNoclip()
    local heightAboveGround
    CreateThread(function()
        while true do
            Wait(1000)

            local playerPed = PlayerPedId()
            local playerCoords = GetEntityCoords(playerPed, true)
            local _, groundZ = GetGroundZFor_3dCoord(playerCoords.x, playerCoords.y, playerCoords.z, false)

            heightAboveGround = playerCoords.z - groundZ
            local playerSpeed = GetEntitySpeed(playerPed)
            local vehicle = GetVehiclePedIsIn(playerPed, false)
            local isInVehicle = IsPedInVehicle(playerPed, vehicle, false)
            local isInWater = IsPedSwimming(playerPed)
            local parachuteState = GetPedParachuteState(playerPed)
            local isFalling = IsPedFalling(playerPed)

            local hasParachute = parachuteState ~= -1

            if not hasParachute and not isInVehicle and not isInWater and not isFalling then
                local noclipType = nil

                if heightAboveGround > 10 then
                    noclipType = 1
                elseif heightAboveGround < 0 then
                    if playerSpeed > 20 then
                        noclipType = 3
                    elseif playerSpeed < 0 then
                        noclipType = 4
                    else
                        noclipType = 2
                    end
                end

                if noclipType then
                    print(tostring(noclipType))
                    print(('Noclip(%d)'):format(noclipType), ('Noclipbypass(%d)'):format(noclipType), 'BypassClient')
                end
            end
        end
    end)
end

AntiNoclip()

local function AntiNoRecoil()
    CreateThread(function()
        while true do
            Wait(2500)

            local playerPed = PlayerPedId()
            local weaponHash = GetSelectedPedWeapon(playerPed)

            if playerPed and weaponHash then
                local recoil = GetWeaponRecoilShakeAmplitude(weaponHash)

                if recoil <= 0.150 then
                    print(('No Recoil detected, recoil: %s'):format(recoil))
                    print('NoRecoil', 'NoRecoil', 'BypassClient')
                end
            end
        end
    end)
end

AntiNoRecoil()

local oTriggerEvent = TriggerEvent
TriggerEvent = function(event, ...)
    print(('Triggering an event %s'):format(event))
    oTriggerEvent(event, ...)
end
