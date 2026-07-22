local Config = elib.require('shared.config')
local games = elib.require('server.gamemodes.games')

local playersInSafezone = {}

local function onEnter(entity)
    local src = NetworkGetEntityOwner(entity)
    if src == 0 or playersInSafezone[src] or games.getFromPlayer(src) then return end

    playersInSafezone[src] = true
    SetPlayerRoutingBucket(src, 1)
    SetRoutingBucketEntityLockdownMode(1, 'strict')
    TriggerClientEvent('pocus_framework:client:zoneEntered', src)
end

local function onExit(entity)
    local src = NetworkGetEntityOwner(entity)
    if src == 0 or not playersInSafezone[src] then return end

    playersInSafezone[src] = nil
    SetPlayerRoutingBucket(src, 0)
    TriggerClientEvent('pocus_framework:client:zoneExited', src)
end

elib.colshapes.newSphere({
    coords = Config.Safezone.coords,
    radius = Config.Safezone.scale,
    onEnter = onEnter,
    onExit = onExit,
})

for _, player in pairs(GetPlayers()) do
    local ped = GetPlayerPed(player)
    local coords = GetEntityCoords(ped)

    if #(coords - Config.Safezone.coords.xyz) <= Config.Safezone.scale then
        onEnter(ped)
    end
end
