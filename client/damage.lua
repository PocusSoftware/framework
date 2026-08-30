local DAMAGE_DISPLAY_MS <const> = 1000
local TEXT_SCALE <const> = 0.35
local TEXT_FONT <const> = 4

local HIT_COLORS <const> = {
    armor = { r = 133, g = 5, b = 237, a = 255 },
    health = { r = 222, g = 37, b = 232, a = 255 },
}

---@param args table
local function handleEntityDamage(args)
    local victim = args[1]
    local attacker = args[2]
    if attacker ~= lib.cache.ped then return end
    if victim == 0 then return end

    TriggerServerEvent('pocus_framework:server:entityDamaged',
        NetworkGetNetworkIdFromEntity(victim),
        args[7],
        GetEntityCoords(victim)
    )
end

---@param damage number
---@param hitType 'armor'|'health'
---@param hitCoords vector3
local function displayDamageText(damage, hitType, hitCoords)
    local startTime = GetGameTimer()
    local color = HIT_COLORS[hitType]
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
---@param hitType 'armor'|'health'
---@param hitCoords vector3
local function onShowDamage(damage, hitType, hitCoords)
    if GetInvokingResource() then return end
    CreateThread(function()
        displayDamageText(damage, hitType, hitCoords)
    end)
end

AddEventHandler('gameEventTriggered', function(name, args)
    if name ~= 'CEventNetworkEntityDamage' then return end
    handleEntityDamage(args)
end)

RegisterNetEvent('pocus_framework:client:damageDealt', onShowDamage)
