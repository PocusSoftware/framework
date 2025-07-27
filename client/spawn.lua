local diedAt, spawnlock = nil, false

local function freezePlayer(freeze)
    SetPlayerControl(cache.playerId, not freeze, 1)
    SetEntityVisible(cache.ped, not freeze, false)
    SetEntityCollision(cache.ped, not freeze, not freeze)
    FreezeEntityPosition(cache.ped, freeze)
    SetPlayerInvincible(cache.playerId, freeze)
    if freeze then ClearPedTasksImmediately(cache.ped) end
end

function SpawnPlayer(cb)
    if spawnlock then return end
    spawnlock = true
    freezePlayer(true)
    local coords, model = vec4(963.8196, -3076.0552, 340.2901, 76.3636),
        `mp_m_freemode_01`
    RequestModel(model)
    while not HasModelLoaded(model) do Wait(0) end
    SetPlayerModel(cache.playerId, model)
    cache.ped = PlayerPedId()
    SetModelAsNoLongerNeeded(model)
    RequestCollisionAtCoord(coords.x, coords.y, coords.z)
    NetworkResurrectLocalPlayer(coords.x, coords.y, coords.z, coords.w, 100,
        false)
    ClearPedTasksImmediately(cache.ped)
    SetPedDefaultComponentVariation(cache.ped)
    local t = GetGameTimer()
    while not HasCollisionLoadedAroundEntity(cache.ped) and (GetGameTimer() - t < 5000) do
        Wait(0)
    end
    ShutdownLoadingScreen()
    if IsScreenFadedOut() then
        DoScreenFadeIn(500)
        while not IsScreenFadedIn() do Wait(0) end
    end
    freezePlayer(false)
    TriggerServerEvent('enty:setBucket', true)
    TriggerEvent('enty_framework:playerDead')
    spawnlock, diedAt = false, nil
    if cb then cb(coords) end
end

AddEventHandler('onClientResourceStart', function(res)
    if res == GetCurrentResourceName() then
        SpawnPlayer()
    end
end)

CreateThread(function()
    local checkInterval = 250
    while true do
        if IsEntityDead(cache.ped) and not spawnlock then
            diedAt = diedAt or GetGameTimer()
            if GetTimeDifference(GetGameTimer(), diedAt) > 3000 then
                SpawnPlayer()
                Wait(1000)
                diedAt = nil
            else
                Wait(checkInterval)
            end
        else
            diedAt = nil
            Wait(1000)
        end
    end
end)
