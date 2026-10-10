local Config = require('client.config')

local MP_TAG_CREW_TAG <const> = 1
local MP_TAG_AUDIO_ICON <const> = 4

local tags = {}
local MAX_TAG_DISTANCE <const> = Config.IdOverhead.maxTagDistance

---@type table<string, integer>
local serverPlayers = {}

RegisterNetEvent('pocus_framework:client:playerIdentified', function(netId, permId)
    if GetInvokingResource() then return end
    serverPlayers[tostring(netId)] = permId
end)

RegisterNetEvent('pocus_framework:client:playerRemoved', function(netId)
    if GetInvokingResource() then return end
    serverPlayers[tostring(netId)] = nil
end)

---@type { name: string, public: boolean, members: table<integer, boolean> }?
local myCrew = nil

---@param player integer
---@return boolean
local function isTalking(player)
    if player == lib.cache.playerId then return false end
    return NetworkIsPlayerTalking(player)
end

---@param player integer
local function removeTag(player)
    if tags[player] then
        RemoveMpGamerTag(tags[player].tag)
        tags[player] = nil
    end
end

---@param crew { name: string, public: boolean, members: integer[] }?
local function applyCrewUpdate(crew)
    if crew then
        local members = {}
        for i = 1, #crew.members do
            members[crew.members[i]] = true
        end
        myCrew = { name = crew.name, public = crew.public, members = members }
    else
        myCrew = nil
    end

    for player in pairs(tags) do
        removeTag(player)
    end
end

RegisterNetEvent('pocus_framework:client:crewUpdated', function(crew)
    if GetInvokingResource() then return end
    applyCrewUpdate(crew)
end)

---@param permId integer
---@return boolean isCrewmate, string crewName, boolean crewIsPrivate
local function crewInfoFor(permId)
    if myCrew and myCrew.members[permId] then
        return true, myCrew.name, not myCrew.public
    end
    return false, '', false
end

local function registerTags()
    local myCoords = GetEntityCoords(lib.cache.ped)

    for netId, permId in pairs(serverPlayers) do
        local player = GetPlayerFromServerId(tonumber(netId) --[[@as integer]])

        if player ~= -1 then
            local ped = GetPlayerPed(player)
            local existing = tags[player]
            local inRange = ped == lib.cache.ped or
              #(myCoords - GetEntityCoords(ped)) <= MAX_TAG_DISTANCE

            if not inRange then
                removeTag(player)
            elseif not existing or existing.ped ~= ped or not IsMpGamerTagActive(existing.tag) then
                removeTag(player)

                local isCrewmate, crewName, crewIsPrivate = crewInfoFor(permId)
                local tag = CreateFakeMpGamerTag(ped, tostring(permId), crewIsPrivate, false, crewName, 0)
                SetMpGamerTagVisibility(tag, MP_TAG_CREW_TAG, isCrewmate)

                tags[player] = {
                    tag = tag,
                    ped = ped,
                    talking = false,
                }
            end
        end
    end
end

CreateThread(function()
    SetMpGamerTagsVisibleDistance(MAX_TAG_DISTANCE)
    applyCrewUpdate(lib.callback.await('pocus_framework:server:GetMyCrew'))

    local initialPlayers = lib.callback.await('pocus_framework:server:GetPlayers') or {}
    for netId, permId in pairs(initialPlayers) do
        if serverPlayers[tostring(netId)] == nil then
            serverPlayers[tostring(netId)] = permId
        end
    end

    while true do
        registerTags()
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
        for player, entry in pairs(tags) do
            local talking = isTalking(player)
            if entry.talking ~= talking then
                entry.talking = talking
                SetMpGamerTagVisibility(entry.tag, MP_TAG_AUDIO_ICON, talking)
            end
        end
        Wait(200)
    end
end)
