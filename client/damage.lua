local hitEntities = {}

local function GetWeaponName(weaponHash)
    local weapons = {
        [453432689] = 'Pistol',
        [3219281620] = 'Pistol MK2',
        [1593441988] = 'Combat Pistol',
        [584646201] = 'AP Pistol',
        [2578377531] = 'Pistol .50',
        [324215364] = 'Micro SMG',
        [736523883] = 'SMG',
        [2024373456] = 'Assault SMG',
        [2701653669] = 'Bullpup SMG',
        [324506233] = 'Pump Shotgun',
        [1432025498] = 'Pump Shotgun MK2',
        [2017895192] = 'Bullpup Shotgun',
        [3800352039] = 'Assault Rifle',
        [961495388] = 'Carbine Rifle',
        [221770926] = 'Carbine Rifle MK2',
        [2025067835] = 'Advanced Rifle',
        [736523883] = 'SMG',
        [2024373456] = 'Assault SMG',
        [2701653669] = 'Bullpup SMG',
        [324506233] = 'Pump Shotgun',
        [1432025498] = 'Pump Shotgun MK2',
        [2017895192] = 'Bullpup Shotgun',
        [3800352039] = 'Assault Rifle',
        [961495388] = 'Carbine Rifle',
        [221770926] = 'Carbine Rifle MK2',
        [2025067835] = 'Advanced Rifle',
        [2939590305] = 'Special Carbine',
        [2634544996] = 'MG',
        [2144741730] = 'Combat MG',
        [1627465347] = 'Gusenberg',
        [736523883] = 'SMG',
        [2024373456] = 'Assault SMG',
        [2701653669] = 'Bullpup SMG',
        [324506233] = 'Pump Shotgun',
        [1432025498] = 'Pump Shotgun MK2',
        [2017895192] = 'Bullpup Shotgun',
        [3800352039] = 'Assault Rifle',
        [961495388] = 'Carbine Rifle',
        [221770926] = 'Carbine Rifle MK2',
        [2025067835] = 'Advanced Rifle',
        [2939590305] = 'Special Carbine',
        [2634544996] = 'MG',
        [2144741730] = 'Combat MG',
        [1627465347] = 'Gusenberg',
        [100416529] = 'Sniper Rifle',
        [205991906] = 'Heavy Sniper',
        [177293209] = 'Heavy Sniper MK2',
        [3342088282] = 'Marksman Rifle',
        [3342088282] = 'Marksman Rifle MK2',
        [1119849713] = 'Minigun',
        [2484170625] = 'Pump Shotgun',
        [4197127369] = 'Pump Shotgun MK2',
        [341774354] = 'Sawed-Off Shotgun',
        [1432025498] = 'Pump Shotgun MK2',
        [2017895192] = 'Bullpup Shotgun',
        [3800352039] = 'Assault Rifle',
        [961495388] = 'Carbine Rifle',
        [221770926] = 'Carbine Rifle MK2',
        [2025067835] = 'Advanced Rifle',
        [2939590305] = 'Special Carbine',
        [2634544996] = 'MG',
        [2144741730] = 'Combat MG',
        [1627465347] = 'Gusenberg',
        [100416529] = 'Sniper Rifle',
        [205991906] = 'Heavy Sniper',
        [177293209] = 'Heavy Sniper MK2',
        [3342088282] = 'Marksman Rifle',
        [3342088282] = 'Marksman Rifle MK2',
        [1119849713] = 'Minigun',
        [2484170625] = 'Pump Shotgun',
        [4197127369] = 'Pump Shotgun MK2',
        [341774354] = 'Sawed-Off Shotgun',
        [4197127369] = 'Pump Shotgun MK2',
        [341774354] = 'Sawed-Off Shotgun',
        [4197127369] = 'Pump Shotgun MK2',
        [341774354] = 'Sawed-Off Shotgun',
        [4197127369] = 'Pump Shotgun MK2',
        [341774354] = 'Sawed-Off Shotgun',
        [4197127369] = 'Pump Shotgun MK2',
        [341774354] = 'Sawed-Off Shotgun',

    }
    return weapons[weaponHash] or ('Unknown (' .. tostring(weaponHash) .. ')')
end

AddEventHandler('gameEventTriggered', function(name, args)
    if name == 'CEventNetworkEntityDamage' then
        local i = 1
        local victim = args[i]
        i = i + 1
        local attacker = args[i]
        i = i + 1

        i = i + 1 -- skip unknown value

        if GetConvarInt('sv_enforceGameBuild', 0) >= 2060 then
            i = i + 1 -- skip unknown 2060 new boolean value
        end
        if GetConvarInt('sv_enforceGameBuild', 0) >= 2189 then
            i = i + 1 -- skip unknown 2189 new boolean value
        end

        local isFatal = args[i] and true or false
        i = i + 1
        local weaponHash = args[i]
        i = i + 1

        i = i + 5 -- skip 5 unknown values

        local isMelee = args[i] and true or false
        i = i + 1
        local vehicleDamageTypeFlag = args[i]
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
                    local weaponName = GetWeaponName(weaponHash)
                    TriggerServerEvent('enty_framework:server:PlayerDead',
                        GetPlayerServerId(NetworkGetPlayerIndexFromPed(attacker)),
                        GetPlayerServerId(NetworkGetPlayerIndexFromPed(victim)),
                        weaponName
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
            else
                local weaponObj = GetCurrentPedWeaponEntityIndex(PlayerPedId())
                local hitCoords = GetEntityCoords(weaponObj)

                CreateThread(function()
                    local startTime = GetGameTimer()

                    while GetGameTimer() - startTime < 1000 do
                        SetDrawOrigin(hitCoords.x, hitCoords.y, hitCoords.z)
                        SetTextScale(0.35, 0.35)
                        SetTextFont(4)
                        SetTextColour(255, 50, 50, 255)
                        SetTextOutline()
                        SetTextCentre(true)
                        BeginTextCommandDisplayText('STRING')
                        AddTextComponentSubstringPlayerName('MISS')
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
        attacker,
        weapon)
        -- Send to NUI
        print(victim, attacker, weapon)
        SendReactMessage('addKill', {
            victim = victim,
            killer = attacker,
            weapon = weapon,
        })
    end)
