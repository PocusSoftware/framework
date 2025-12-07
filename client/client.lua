AddEventHandler('gameEventTriggered', function(name, args)
    print('game event ' .. name .. ' (' .. json.encode(args) .. ')')
end)

CreateThread(function()
    RequestModel(Config.Safezone.modelHash)
    while not HasModelLoaded(Config.Safezone.modelHash) do
        Wait(0)
    end
end)

AddEventHandler('onResourceStop', function(resourceName)
    if GetCurrentResourceName() ~= resourceName then return end
    SetModelAsNoLongerNeeded(Config.Safezone.modelHash)
end)
