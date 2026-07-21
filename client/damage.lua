local DAMAGE_DISPLAY_MS <const> = 1000
local TEXT_SCALE <const> = 0.35
local TEXT_FONT <const> = 4

local ARMOR_HIT_COLOR = { r = 133, g = 5, b = 237, a = 255 }
local HEALTH_HIT_COLOR = { r = 222, g = 37, b = 232, a = 255 }

---@param args table
local function handleEntityDamage(args)
    local victim = args[1]
    local attacker = args[2]
    if attacker ~= elib.cache.ped then return end
    if victim == 0 then return end

    TriggerServerEvent('pocus_framework:server:entityDamaged',
        NetworkGetNetworkIdFromEntity(victim),
        args[7],
        GetEntityCoords(victim)
    )
end

---@param damage number
---@param isArmorHit boolean
---@param hitCoords vector3
local function displayDamageText(damage, isArmorHit, hitCoords)
    local startTime = GetGameTimer()
    local color = isArmorHit and ARMOR_HIT_COLOR or HEALTH_HIT_COLOR
    local damageStr = tostring(damage)

    while GetGameTimer() - startTime < DAMAGE_DISPLAY_MS do
        SetDrawOrigin(hitCoords.x, hitCoords.y, hitCoords.z)
        SetTextScale(TEXT_SCALE, TEXT_SCALE)
        SetTextFont(TEXT_FONT)
        SetTextColour(color.r, color.g, color.b, color.a)
        SetTextOutline()
        SetTextCentre(true)
        BeginTextCommandDisplayText('STRING')
        AddTextComponentSubstringPlayerName(damageStr)
        EndTextCommandDisplayText(0.0, 0.0)
        ClearDrawOrigin()
        Wait(0)
    end
end

---@param damage number
---@param isArmorHit boolean
---@param hitCoords vector3
local function onShowDamage(damage, isArmorHit, hitCoords)
    if GetInvokingResource() then return end
    CreateThread(function()
        displayDamageText(damage, isArmorHit, hitCoords)
    end)
end

AddEventHandler('gameEventTriggered', function(name, args)
    if name ~= 'CEventNetworkEntityDamage' then return end
    handleEntityDamage(args)
end)

RegisterNetEvent('pocus_framework:client:damageDealt', onShowDamage)
