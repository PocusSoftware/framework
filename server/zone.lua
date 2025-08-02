RegisterNetEvent('enty:setBucket', function(isEnteringZone)
    local src = source
    local bucket = isEnteringZone and 1 or 0
    local playerPed = GetPlayerPed(src)
    local playerCoords = GetEntityCoords(playerPed)
    local distance = #(playerCoords - Config.Safezone.coords.xyz)

    if (distance > Config.Safezone.scale) == isEnteringZone then return end

    SetPlayerRoutingBucket(source, bucket)
    SetRoutingBucketEntityLockdownMode(bucket, 'strict')
end)

RegisterNetEvent('enty:playerLeftSafezone', function()
    local source = source
    local playerPed = GetPlayerPed(source)
    local netId = NetworkGetNetworkIdFromEntity(playerPed)
    TriggerClientEvent('enty:startInvulnerabilityFlash', -1, netId)
end)
