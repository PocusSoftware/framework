local Config = elib.require('shared.config')

local DEATH_RESPAWN_DELAY <const> = 3000
local COLLISION_TIMEOUT <const> = 5000
local FADE_DURATION <const> = 500
local MODEL_TIMEOUT <const> = 5000
local PED_READY_TIMEOUT <const> = 5000
local SPAWN_COORDS = Config.Safezone.coords
local SPAWN_MODEL = `mp_m_freemode_01`

local deathTime = nil
local isSpawning = false

local function freezePlayer()
    local playerId, ped = elib.cache.playerId, PlayerPedId()
    SetPlayerControl(playerId, false, 1)
    SetEntityVisible(ped, false, false)
    SetEntityCollision(ped, false, false)
    FreezeEntityPosition(ped, true)
    SetPlayerInvincible(playerId, true)
    ClearPedTasksImmediately(ped)
end


local function unfreezePlayer()
    local playerId, ped = elib.cache.playerId, PlayerPedId()
    SetPlayerControl(playerId, true, 1)
    SetEntityVisible(ped, true, false)
    SetEntityAlpha(ped, 255, false)
    SetEntityCollision(ped, true, true)
    FreezeEntityPosition(ped, false)
    SetPlayerInvincible(playerId, false)
end

---@param model integer
---@return integer
local function awaitPlayerPed(model)
    local timeout = GetGameTimer() + PED_READY_TIMEOUT
    while GetGameTimer() < timeout do
        local ped = PlayerPedId()
        if ped ~= 0 and DoesEntityExist(ped) and GetEntityModel(ped) == model then
            return ped
        end
        Wait(50)
    end

    return PlayerPedId()
end


local function awaitFadeIn()
    if not IsScreenFadedOut() then return end
    DoScreenFadeIn(FADE_DURATION)
    local timeout = GetGameTimer() + FADE_DURATION * 2
    while not IsScreenFadedIn() and GetGameTimer() < timeout do Wait(50) end
end


local function spawnPlayer()
    if isSpawning then return end
    isSpawning = true
    freezePlayer()

    RequestModel(SPAWN_MODEL)
    local timeout = GetGameTimer() + MODEL_TIMEOUT
    while not HasModelLoaded(SPAWN_MODEL) and GetGameTimer() < timeout do Wait(50) end

    if not HasModelLoaded(SPAWN_MODEL) then
        unfreezePlayer()
        isSpawning = false
        return
    end

    SetPlayerModel(elib.cache.playerId, SPAWN_MODEL)
    SetModelAsNoLongerNeeded(SPAWN_MODEL)

    local playerPed = awaitPlayerPed(SPAWN_MODEL --[[@as integer]])

    RequestCollisionAtCoord(SPAWN_COORDS.x, SPAWN_COORDS.y, SPAWN_COORDS.z)
    NetworkResurrectLocalPlayer(SPAWN_COORDS.x, SPAWN_COORDS.y, SPAWN_COORDS.z, SPAWN_COORDS.w or 0.0, 100, false)
    ClearPedTasksImmediately(playerPed)
    SetPedDefaultComponentVariation(playerPed)
    SetEntityVisible(playerPed, true, false)
    SetEntityAlpha(playerPed, 255, false)
    SetEntityCollision(playerPed, true, true)
    FreezeEntityPosition(playerPed, false)

    timeout = GetGameTimer() + COLLISION_TIMEOUT
    while not HasCollisionLoadedAroundEntity(playerPed) and GetGameTimer() < timeout do Wait(100) end

    ShutdownLoadingScreen()
    awaitFadeIn()
    unfreezePlayer()

    TriggerServerEvent('pocus_framework:server:setBucket', true)
    TriggerServerEvent('pocus_framework:server:playerSpawned')
    TriggerEvent('pocus_framework:client:playerSpawned')

    deathTime = nil
    isSpawning = false
end

---@param resourceName string
local function onResourceStart(resourceName)
    if resourceName ~= elib.cache.resource then return end
    spawnPlayer()
end

---@param event string
---@param data table
local function onGameEvent(event, data)
    if event ~= 'CEventNetworkEntityDamage' then return end

    local victim = data[1]
    local victimKilled = data[6]
    if victim ~= elib.cache.ped or not victimKilled or deathTime then return end
    if not IsEntityDead(elib.cache.ped) then return end

    deathTime = GetGameTimer()

    local function respawnAfterDelay()
        if not deathTime then return end
        spawnPlayer()
    end

    SetTimeout(DEATH_RESPAWN_DELAY, respawnAfterDelay)
end


local function killSelf()
    SetEntityHealth(elib.cache.ped, 0)
end

AddEventHandler('onClientResourceStart', onResourceStart)
AddEventHandler('gameEventTriggered', onGameEvent)
RegisterCommand('die', killSelf, false)
