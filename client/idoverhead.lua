local tags = {}

---@param _ table
local function registerTags(_)
    local serverPlayers = elib.callback.await('pocus_framework:server:GetPlayers')

    for netId, permId in pairs(serverPlayers) do
        local player = GetPlayerFromServerId(tonumber(netId) --[[@as integer]])

        if player ~= -1 then
            local ped = GetPlayerPed(player)

            if not tags[player] or tags[player].ped ~= ped or not IsMpGamerTagActive(tags[player].tag) then
                if tags[player] then
                    RemoveMpGamerTag(tags[player].tag)
                end

                tags[player] = {
                    tag = CreateFakeMpGamerTag(ped, tostring(permId), false, false,
                        '', 0),
                    ped = ped,
                }
            end
        end
    end
end

CreateThread(function()
    SetMpGamerTagsVisibleDistance(20)

    while true do
        registerTags(GetActivePlayers())
        for player in pairs(tags) do
            if GetPlayerServerId(player) == -1 then
                tags[player] = nil
            end
        end
        Wait(5000)
    end
end)
