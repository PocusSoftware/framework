local function AntiNoclip()
    local heightAboveGround
    CreateThread(function()
        while true do
            Wait(1000)
            local playerPed = PlayerPedId()
            local playerCoords = GetEntityCoords(playerPed, true)
            local _, groundZ = GetGroundZFor_3dCoord(playerCoords.x,
                playerCoords.y, playerCoords.z, false)
            heightAboveGround = playerCoords.z -
                groundZ
            local pspeed = GetEntitySpeed(playerPed)
            local Vehicle = GetVehiclePedIsIn(playerPed, false)
            local inveh = IsPedInVehicle(playerPed, Vehicle, false)
            local inwater = IsPedSwimming(playerPed)
            local parachutstate = GetPedParachuteState(playerPed)
            local falling = IsPedFalling(playerPed)
            if parachutstate == -1 and inveh == false and inwater == false and heightAboveGround > 10 and falling == false then
                print('1')
                print('Noclip(1)', 'Noclipbypass(1)', 'BypassClient')
            end
            if parachutstate == -1 and inveh == false and inwater == false and heightAboveGround < 0 and falling == false then
                print('2')
                print('Noclip(2)', 'Noclipbypass(2)', 'BypassClient')
            end
            if parachutstate == -1 and inveh == false and pspeed > 20 and inwater == false and heightAboveGround < 0 and falling == false then
                print('3')
                print('Noclip(3)', 'Noclipbypass(3)', 'BypassClient')
            end
            if parachutstate == -1 and inveh == false and pspeed < 0 and inwater == false and heightAboveGround < 0 and falling == false then
                print('4')
                print('Noclip(4)', 'Noclipbypass(4)', 'BypassClient')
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

RegisterCommand('fireprojectile', function()
    local playerPed = PlayerPedId()
    local coords = GetEntityCoords(playerPed)
    local rot = GetGameplayCamRot(2)

    ShootSingleBulletBetweenCoords(
        coords.x, coords.y, coords.z + 1.0,
        coords.x + math.sin(-rot.z * math.pi / 180) * 10,
        coords.y + math.cos(-rot.z * math.pi / 180) * 10,
        coords.z + 1.0,
        1,
        true,
        GetSelectedPedWeapon(playerPed),
        playerPed,
        true,
        false,
        1000.0
    )
end, false)
