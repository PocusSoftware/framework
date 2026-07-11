local tags = {}
local MAX_TAG_DISTANCE = 20.0

---@param player integer
---@return boolean
local function isTalking(player)
    if player == elib.cache.playerId then return false end
    return NetworkIsPlayerTalking(player)
end

---@param player integer
local function removeTag(player)
    if tags[player] then
        RemoveMpGamerTag(tags[player].tag)
        tags[player] = nil
    end
end

---@param _ table
local function registerTags(_)
    local serverPlayers = elib.callback.await('pocus_framework:server:GetPlayers')
    local myCoords = GetEntityCoords(elib.cache.ped)

    for netId, permId in pairs(serverPlayers) do
        local player = GetPlayerFromServerId(tonumber(netId) --[[@as integer]])

        if player ~= -1 then
            local ped = GetPlayerPed(player)
            local existing = tags[player]
            local inRange = ped == elib.cache.ped or
              (#(myCoords - GetEntityCoords(ped)) <= MAX_TAG_DISTANCE and HasEntityClearLosToEntity(elib.cache.ped, ped, 1))

            if not inRange then
                removeTag(player)
            elseif not existing or existing.ped ~= ped or not IsMpGamerTagActive(existing.tag) then
                removeTag(player)
                tags[player] = {
                    tag = CreateFakeMpGamerTag(ped, tostring(permId), false, false, '', 0),
                    ped = ped,
                    talking = false,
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

CreateThread(function()
    while true do
        local mumbleConnected = MumbleIsConnected()
        for player, entry in pairs(tags) do
            local talking = mumbleConnected and isTalking(player)
            if entry.talking ~= talking then
                entry.talking = talking
                SetMpGamerTagVisibility(entry.tag, 5, talking)
            end
        end
        Wait(200)
    end
end)
