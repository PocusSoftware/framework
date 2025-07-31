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

-- this needs to patched
-- MachoInjectResource("any", [[
-- RegisterCommand('digga', function()
--     local shooter = PlayerPedId()
--     local shooterCoords = GetPedBoneCoords(shooter, 31086, 0.0, 0.0, 0.0) -- Head position
--     local _, aimedAtEntity = GetEntityPlayerIsFreeAimingAt(PlayerId())

--     if aimedAtEntity and IsEntityAPed(aimedAtEntity) and IsPedAPlayer(aimedAtEntity) then
--         local targetCoords = GetPedBoneCoords(aimedAtEntity, 31086, 0.0, 0.0, 0.0) -- Target head
--         local weaponHash = GetSelectedPedWeapon(shooter)

--         ShootSingleBulletBetweenCoords(
--             shooterCoords.x, shooterCoords.y, shooterCoords.z,
--             targetCoords.x, targetCoords.y, targetCoords.z,
--             250, -- Damage
--             true, -- Pure Accuracy
--             weaponHash,
--             shooter,
--             true, -- Audible
--             false, -- Invisible
--             100.0 -- Speed
--         )
--     else
--         print("No valid player targeted.")
--     end
-- end, false)
-- ]])
