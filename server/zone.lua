local Config = elib.require('shared.config')

RegisterNetEvent('pocus_framework:server:setBucket', function(isEnteringZone)
    if GetInvokingResource() then return end
    local src = source
    local bucket = isEnteringZone and 1 or 0
    local playerPed = GetPlayerPed(src)
    local playerCoords = GetEntityCoords(playerPed)
    local distance = #(playerCoords - Config.Safezone.coords.xyz)

    if (distance > Config.Safezone.scale) == isEnteringZone then return end

    SetPlayerRoutingBucket(source, bucket)
    SetRoutingBucketEntityLockdownMode(bucket, 'strict')
end)
