CreateThread(function()
    while true do
        local players = lib.callback.await(
            'enty_framework:server:GetPlayers')
        for _, player in pairs(players) do
            CreateFakeMpGamerTag(
                NetToPed(player.ped),
                tostring(player.permId),
                false, false, '', 0)
            SetMpGamerTagsVisibleDistance(20)
        end
        Wait(5000)
    end
end)
