local dbLeaderboard = lib.require('server.database.leaderboard')

local function broadcastLeaderboards()
    local data = {
        kills = dbLeaderboard.GetTopKills(),
        deaths = dbLeaderboard.GetTopDeaths(),
    }
    TriggerClientEvent('enty_framework:client:receiveLeaderboards', -1, data)
end

RegisterNetEvent('enty_framework:server:requestLeaderboards', function()
    local src = source
    local data = {
        kills = dbLeaderboard.GetTopKills(),
        deaths = dbLeaderboard.GetTopDeaths(),
    }
    TriggerClientEvent('enty_framework:client:receiveLeaderboards', src, data)
end)

CreateThread(function()
    while true do
        Wait(30000)
        broadcastLeaderboards()
    end
end)

AddEventHandler('onResourceStart', function(resourceName)
    if GetCurrentResourceName() ~= resourceName then return end
    broadcastLeaderboards()
end)
