local diedAt, coords, model = nil, Config.Safezone.coords, `mp_m_freemode_01`

local function freezePlayer(freeze)
    SetPlayerControl(cache.playerId, not freeze, 1)
    SetEntityVisible(cache.ped, not freeze, false)
    SetEntityCollision(cache.ped, not freeze, not freeze)
    FreezeEntityPosition(cache.ped, freeze)
    SetPlayerInvincible(cache.playerId, freeze)
    if freeze then ClearPedTasksImmediately(cache.ped) end
end

local function SpawnPlayer(cb)
    freezePlayer(true)
    RequestModel(model)
    while not HasModelLoaded(model) do Wait(0) end
    SetPlayerModel(cache.playerId, model)
    SetModelAsNoLongerNeeded(model)
    RequestCollisionAtCoord(coords.x, coords.y, coords.z)
    NetworkResurrectLocalPlayer(coords.x, coords.y, coords.z, coords.w, 100,
        e)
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
    TriggerServerEvent('enty_framework:setBucket', true)
    TriggerEvent('enty_framework:playerDead')
    diedAt = nil
    if cb then cb(coords) end
end

AddEventHandler('onClientResourceStart', function(resourceName)
    if resourceName ~= cache.resource then return end
    SpawnPlayer()
end)

CreateThread(function()
    local checkInterval = 250
    while true do
        if not IsEntityDead(cache.ped) then
            diedAt = nil
            Wait(checkInterval)
        else
            diedAt = diedAt or GetGameTimer()
            if GetTimeDifference(GetGameTimer(), diedAt) > 3000 then
                SpawnPlayer()
                Wait(1000)
                diedAt = nil
            else
                Wait(checkInterval)
            end
        end
    end
end)
