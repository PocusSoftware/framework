local NetToPed = NetToPed

CreateThread(function()
    while true do
        local players = lib.callback.await(
            'enty_framework:server:GetPlayers')
        for i = 1, #players do
            local player = players[i]
            if DoesEntityExist(NetToPed(player.ped)) then
                CreateFakeMpGamerTag(
                    NetToPed(player.ped),
                    tostring(player.permId),
                    false, false, '', 0)
                SetMpGamerTagsVisibleDistance(20)
            end
        end
        Wait(5000)
    end
end)
