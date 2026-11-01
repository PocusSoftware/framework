local Config = require('core.client.config')

local MP_TAG_GAMER_NAME <const> = 0
local MP_TAG_CREW_TAG <const> = 1
local MP_TAG_AUDIO_ICON <const> = 4

local tags = {}
local MAX_TAG_DISTANCE <const> = Config.IdOverhead.maxTagDistance
local HIDDEN_IN <const> = Config.IdOverhead.hiddenIn

---@type table<string, integer>
local serverPlayers = {}

lib.onClient(lib.CLIENT_EVENT.PLAYER_IDENTIFIED, function(payload)
    serverPlayers[tostring(payload.serverId)] = payload.permanentId
end)

lib.onClient(lib.CLIENT_EVENT.PLAYER_REMOVED, function(payload)
    serverPlayers[tostring(payload.serverId)] = nil
end)

---@type { name: string, public: boolean, members: table<integer, boolean> }?
local myCrew = nil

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

lib.onClient(lib.CLIENT_EVENT.CREW_UPDATED, function(payload)
    applyCrewUpdate(payload.crew)
end)

--- Ids and crew tags only show while Z is held, the talking icon always.
---@param entry { tag: integer, crewmate: boolean }
---@param shown boolean
local function setTagShown(entry, shown)
    SetMpGamerTagVisibility(entry.tag, MP_TAG_GAMER_NAME, shown)
    SetMpGamerTagVisibility(entry.tag, MP_TAG_CREW_TAG, shown and entry.crewmate)
end

lib.onCache('hudInfo', function(shown)
    for _, entry in pairs(tags) do
        setTagShown(entry, shown == true)
    end
end)

---@param permId integer
---@return boolean isCrewmate, string crewName, boolean crewIsPrivate
local function crewInfoFor(permId)
    if myCrew?.members[permId] then
        return true, myCrew.name, not myCrew.public
    end
    return false, '', false
end

---@return boolean
local function tagsHidden()
    local mode = lib.cache.game?.mode
    return mode ~= nil and HIDDEN_IN[mode] == true
end

local function registerTags()
    if tagsHidden() then return end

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
                local entry = {
                    tag = tag,
                    ped = ped,
                    talking = false,
                    crewmate = isCrewmate,
                }
                setTagShown(entry, lib.cache.hudInfo == true)
                tags[player] = entry
            end
        end
    end
end

-- Tags go the moment a mode without them starts, and come back when it ends.
lib.onCache('game', function()
    if tagsHidden() then
        for player in pairs(tags) do
            removeTag(player)
        end
    else
        registerTags()
    end
end)

CreateThread(function()
    SetMpGamerTagsVisibleDistance(MAX_TAG_DISTANCE)
    applyCrewUpdate(lib.callback.await(lib.CALLBACK.GET_MY_CREW))

    local initialPlayers = lib.callback.await(lib.CALLBACK.GET_PLAYERS) or {}
    for netId, permId in pairs(initialPlayers) do
        if serverPlayers[tostring(netId)] == nil then
            serverPlayers[tostring(netId)] = permId
        end
    end

    while true do
        registerTags()
        for player in pairs(tags) do
            if not NetworkIsPlayerActive(player) then
                removeTag(player)
            end
        end
        Wait(5000)
    end
end)

CreateThread(function()
    while true do
        -- The own tag never shows the icon, so it is skipped before any native.
        local me = lib.cache.playerId
        for player, entry in pairs(tags) do
            if player ~= me then
                local talking = NetworkIsPlayerActive(player) and NetworkIsPlayerTalking(player)
                if entry.talking ~= talking then
                    entry.talking = talking
                    SetMpGamerTagVisibility(entry.tag, MP_TAG_AUDIO_ICON, talking)
                end
            end
        end
        Wait(200)
    end
end)
