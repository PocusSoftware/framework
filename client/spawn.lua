local DEATH_RESPAWN_DELAY = 3000
local COLLISION_TIMEOUT = 5000
local FADE_DURATION = 500
local CHECK_INTERVAL = 1000
local MODEL_TIMEOUT = 5000

local coords = Config.Safezone.coords
local model = `mp_m_freemode_01`
local diedAt = nil
local isSpawning = false

local function freezePlayer(freeze)
    local playerId, ped = cache.playerId, cache.ped
    SetPlayerControl(playerId, not freeze, 1)
    SetEntityVisible(ped, not freeze, false)
    SetEntityCollision(ped, not freeze, not freeze)
    FreezeEntityPosition(ped, freeze)
    SetPlayerInvincible(playerId, freeze)
    if freeze then ClearPedTasksImmediately(ped) end
end

local function SpawnPlayer(cb)
    if isSpawning then return end
    isSpawning = true
    freezePlayer(true)

    RequestModel(model)
    local timeout = GetGameTimer() + MODEL_TIMEOUT
    while not HasModelLoaded(model) and GetGameTimer() < timeout do Wait(50) end

    if not HasModelLoaded(model) then
        freezePlayer(false)
        isSpawning = false
        return
    end

    SetPlayerModel(cache.playerId, model)
    SetModelAsNoLongerNeeded(model)
    RequestCollisionAtCoord(coords.x, coords.y, coords.z)
    NetworkResurrectLocalPlayer(coords.x, coords.y, coords.z, coords.w or 0.0, 100, false)
    ClearPedTasksImmediately(cache.ped)
    SetPedDefaultComponentVariation(cache.ped)

    timeout = GetGameTimer() + COLLISION_TIMEOUT
    while not HasCollisionLoadedAroundEntity(cache.ped) and GetGameTimer() < timeout do Wait(100) end

    ShutdownLoadingScreen()
    if IsScreenFadedOut() then
        DoScreenFadeIn(FADE_DURATION)
        timeout = GetGameTimer() + FADE_DURATION * 2
        while not IsScreenFadedIn() and GetGameTimer() < timeout do Wait(50) end
    end

    freezePlayer(false)
    TriggerServerEvent('enty_framework:server:setBucket', true)
    TriggerServerEvent('enty_framework:server:playerSpawned')
    TriggerEvent('enty_framework:client:playerSpawned')

    diedAt, isSpawning = nil, false
    if cb then cb(coords) end
end

AddEventHandler('onClientResourceStart', function(resourceName)
    if resourceName == cache.resource then SpawnPlayer() end
end)

CreateThread(function()
    while true do
        local waitTime = CHECK_INTERVAL
        if diedAt then
            local timeSinceDeath = GetTimeDifference(GetGameTimer(), diedAt)
            waitTime = DEATH_RESPAWN_DELAY - timeSinceDeath
            if waitTime < 100 then waitTime = 100 end
        end
        Wait(waitTime)

        if IsEntityDead(cache.ped) then
            diedAt = diedAt or GetGameTimer()
            if GetTimeDifference(GetGameTimer(), diedAt) >= DEATH_RESPAWN_DELAY then
                SpawnPlayer()
                Wait(1000)
            end
        else
            diedAt = nil
        end
    end
end)
