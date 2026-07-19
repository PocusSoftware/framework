local Config = elib.require('shared.config')

local DEATH_RESPAWN_DELAY <const> = 3000
local LOAD_TIMEOUT <const> = 5000
local SPAWN_COORDS = Config.Safezone.coords
local SPAWN_MODEL = `mp_m_freemode_01`

---@param shouldFreeze boolean
local function toggleFreeze(shouldFreeze)
    local playerId = elib.cache.playerId
    local ped = PlayerPedId()

    SetPlayerControl(playerId, not shouldFreeze, 1)
    SetEntityVisible(ped, not shouldFreeze, false)
    SetEntityAlpha(ped, shouldFreeze and 0 or 255, false)
    SetEntityCollision(ped, not shouldFreeze, not shouldFreeze)
    FreezeEntityPosition(ped, shouldFreeze)
    SetPlayerInvincible(playerId, shouldFreeze)

    if shouldFreeze then
        ClearPedTasksImmediately(ped)
    end
end

---@param model integer
---@return boolean
local function awaitSetPlayerModel(model)
    RequestModel(model)
    local timeout = GetGameTimer() + LOAD_TIMEOUT

    while not HasModelLoaded(model) and GetGameTimer() < timeout do
        Wait(50)
    end

    if not HasModelLoaded(model) then
        return false
    end

    SetPlayerModel(elib.cache.playerId, model)
    SetModelAsNoLongerNeeded(model)

    return true
end

---@param model integer
---@return integer
local function awaitPlayerPed(model)
    local timeout = GetGameTimer() + LOAD_TIMEOUT
    local ped

    repeat
        ped = PlayerPedId()
        if ped ~= 0 and DoesEntityExist(ped) and GetEntityModel(ped) == model then
            return ped
        end

        Wait(50)
    until GetGameTimer() < timeout

    return ped
end

local function awaitFadeOut()
    if IsScreenFadingOut() or IsScreenFadedOut() then
        return
    end
    DoScreenFadeOut(LOAD_TIMEOUT)
    local timeout = GetGameTimer() + LOAD_TIMEOUT * 2
    while not IsScreenFadedOut() and GetGameTimer() < timeout do
        Wait(50)
    end
end

local function awaitFadeIn()
    if IsScreenFadingIn() or IsScreenFadedIn() then
        return
    end
    DoScreenFadeIn(LOAD_TIMEOUT)
    local timeout = GetGameTimer() + LOAD_TIMEOUT * 2
    while not IsScreenFadedIn() and GetGameTimer() < timeout do
        Wait(50)
    end
end

---@param playerPed integer
---@param coords vector3 | vector4
local function awaitResurrect(playerPed, coords)
    RequestCollisionAtCoord(coords.x, coords.y, coords.z)
    NetworkResurrectLocalPlayer(coords.x, coords.y, coords.z, coords.w or 0.0, 100, false)
    ClearPedTasksImmediately(playerPed)
    SetPedDefaultComponentVariation(playerPed)

    local timeout = GetGameTimer() + LOAD_TIMEOUT
    while not HasCollisionLoadedAroundEntity(playerPed) and GetGameTimer() < timeout do
        Wait(50)
    end
end

local deathTime = nil
local isSpawning = false

---@param coords vector3 | vector4
local function spawn(coords)
    if isSpawning then
        return
    end

    isSpawning = true
    deathTime = nil

    awaitFadeOut()
    toggleFreeze(true)

    ShutdownLoadingScreen()
    ShutdownLoadingScreenNui()

    awaitSetPlayerModel(SPAWN_MODEL --[[@as integer]])
    local playerPed = awaitPlayerPed(SPAWN_MODEL --[[@as integer]])

    awaitResurrect(playerPed, coords)

    toggleFreeze(false)
    awaitFadeIn()

    isSpawning = false

    TriggerServerEvent('pocus_framework:server:playerSpawned')
    TriggerEvent('pocus_framework:client:playerSpawned')
end

RegisterCommand('die', function()
    SetEntityHealth(elib.cache.ped, 0)
end, false)

---@param event string
---@param data table
AddEventHandler('gameEventTriggered', function(event, data)
    if event ~= 'CEventNetworkEntityDamage' then return end

    local victim = data[1]
    local victimKilled = data[6]
    if deathTime ~= nil or victim ~= elib.cache.ped or victimKilled == nil then
        return
    end
    if not IsEntityDead(elib.cache.ped) then return end

    deathTime = GetGameTimer()
    TriggerServerEvent('pocus_framework:server:PlayerDead')

    SetTimeout(DEATH_RESPAWN_DELAY, function()
        if not deathTime then return end
        spawn(SPAWN_COORDS)
    end)
end)

CreateThread(function()
    while not NetworkIsSessionStarted() do
        Wait(500)
    end

    spawn(SPAWN_COORDS)
end)

RegisterNetEvent('pocus_framework:client:spawn', function(coords)
    spawn(coords)
end)
