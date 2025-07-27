local function createSafezoneMarker()
    return lib.marker.new({
        coords = Config.Safezone.coords,
        type = Config.Safezone.markerType,
        color = Config.Safezone.color,
        width = Config.Safezone.scale,
        height = Config.Safezone.scale,
    })
end

local function createSafezonePoint()
    return lib.points.new({
        coords = Config.Safezone.coords,
        distance = Config.Safezone.scale,
    })
end

local function killPlayerInZone()
    SetEntityHealth(PlayerPedId(), 0)
end

lib.zones.box({
    coords = vec3(963.8196, -3076.0552, 335.29),
    size = vec3(125, 125, 3),
    rotation = 80,
    debug = false,
    onEnter = killPlayerInZone,
    onExit = killPlayerInZone,
})

local function enablePvP(state)
    SetCanAttackFriendly(cache.ped, state, false)
    NetworkSetFriendlyFireOption(state)
end

local function giveSafezoneWeapon()
    GiveWeaponToPed(cache.ped, GetHashKey('weapon_appistol'), 255, false, true)
end

local function setPlayerAlpha(alpha)
    SetEntityAlpha(cache.ped, alpha, false)
end

local function setBucket(inSafezone)
    TriggerServerEvent('enty:setBucket', inSafezone)
end

local function createSafezoneBlip()
    local blip = AddBlipForCoord(Config.Safezone.coords.x,
        Config.Safezone.coords.y, Config.Safezone.coords.z)
    SetBlipSprite(blip, Config.Safezone.blipSprite)
    SetBlipDisplay(blip, Config.Safezone.blipDisplay)
    SetBlipScale(blip, Config.Safezone.blipScale)
    SetBlipColour(blip, Config.Safezone.blipColor)
    SetBlipAsShortRange(blip, Config.Safezone.blipShortRange)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentString(Config.Safezone.blipName)
    EndTextCommandSetBlipName(blip)
end

local invulnTimer = nil
local invulnFlashThread = nil
local function startInvulnerability(duration)
    if invulnTimer then return end
    enablePvP(false)
    invulnTimer = true
    invulnFlashThread = true
    CreateThread(function()
        local flash = false
        local endTime = GetGameTimer() + duration
        while GetGameTimer() < endTime and invulnFlashThread do
            setPlayerAlpha(flash and 100 or 255)
            flash = not flash
            Wait(250)
        end
        setPlayerAlpha(255)
        enablePvP(true)
        invulnTimer = nil
        invulnFlashThread = nil
    end)
end

local function stopInvulnerabilityFlash()
    invulnFlashThread = nil
    setPlayerAlpha(100)
end

local marker = createSafezoneMarker()
local point = createSafezonePoint()

function point:onEnter()
    setBucket(true)
    enablePvP(false)
    giveSafezoneWeapon()
    InZone = true
    TriggerEvent('enty_framework:client:zoneEntered')
    if invulnTimer then
        invulnTimer = nil
        stopInvulnerabilityFlash()
        Wait(100)
        enablePvP(false)
    end
end

function point:onExit()
    setBucket(false)
    InZone = false
    TriggerEvent('enty_framework:client:zoneExited')
    TriggerServerEvent('enty:playerLeftSafezone')
    startInvulnerability(2000)
end

RegisterNetEvent('enty:startInvulnerabilityFlash', function(netId)
    Wait(1000)
    local targetPed = NetToPed(netId)
    if not DoesEntityExist(targetPed) or targetPed == cache.ped then return end
    CreateThread(function()
        local flash = false
        local endTime = GetGameTimer() + 1000
        while GetGameTimer() < endTime and DoesEntityExist(targetPed) do
            SetEntityAlpha(targetPed, flash and 100 or 255, false)
            flash = not flash
            Wait(250)
        end
        if DoesEntityExist(targetPed) then
            SetEntityAlpha(targetPed, 255, false)
        end
    end)
end)

function point:nearby()
    marker:draw()
end

createSafezoneBlip()
