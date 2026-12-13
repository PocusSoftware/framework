---@class GameModeOptions
---@field overheadIds boolean? Show player IDs unless explicitly disabled.

local Config = require('addons.playernames.config.client')

local MP_TAG_GAMER_NAME <const> = 0
local MP_TAG_CREW_TAG <const> = 1
local MP_TAG_AUDIO_ICON <const> = 4

local tags = {}
local MAX_TAG_DISTANCE <const> = Config.PlayerNames.maxTagDistance

local serverPlayers <const> = core.players.all()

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

lib.onCache('crew', applyCrewUpdate)

---@param entry { tag: integer, crewmate: boolean, talking: boolean }
---@param shown boolean
local function setTagShown(entry, shown)
    SetMpGamerTagVisibility(entry.tag, MP_TAG_GAMER_NAME, shown)
    SetMpGamerTagVisibility(entry.tag, MP_TAG_CREW_TAG, shown and entry.crewmate)
    if not shown and entry.talking then
        entry.talking = false
        SetMpGamerTagVisibility(entry.tag, MP_TAG_AUDIO_ICON, false)
    end
end

---@type fun()
local startTalkingLoop

---@return boolean
local function tagsShown()
    return lib.cache.playerNames == true or lib.cache.infoHeld == true
end

local function refreshShown()
    local shown = tagsShown()
    for _, entry in pairs(tags) do
        setTagShown(entry, shown)
    end
    if shown then startTalkingLoop() end
end

local KVP_KEY <const> = 'playernames_always'
lib.cache.set('playerNames', GetResourceKvpString(KVP_KEY) == 'true')

lib.onCache('playerNames', function(shown)
    SetResourceKvp(KVP_KEY, tostring(shown == true))
    refreshShown()
end)

lib.onCache('infoHeld', refreshShown)

core.settings.define('playerNames', {
    label = lib.locale('settings.player_names.label'),
    kind = 'toggle',
    get = function() return lib.cache.playerNames == true end,
    set = function(on) lib.cache.set('playerNames', on == true) end,
})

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
    return core.gamemode.option('overheadIds') == false
end

local TALK_INTERVAL <const> = 250

---@return boolean
local function hasOtherTags()
    local own = lib.cache.playerId
    for player in pairs(tags) do
        if player ~= own then return true end
    end
    return false
end

startTalkingLoop = lib.activeLoop(function()
    return tagsShown() and hasOtherTags()
end, function()
    local own = lib.cache.playerId
    for player, entry in pairs(tags) do
        if player ~= own then
            local talking = NetworkIsPlayerActive(player) and NetworkIsPlayerTalking(player)
            if entry.talking ~= talking then
                entry.talking = talking
                SetMpGamerTagVisibility(entry.tag, MP_TAG_AUDIO_ICON, talking)
            end
        end
    end
    return TALK_INTERVAL
end)

local function registerTags()
    if tagsHidden() then return end

    local myCoords = GetEntityCoords(lib.cache.ped)

    for serverId, permId in pairs(serverPlayers) do
        local player = GetPlayerFromServerId(serverId)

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
                setTagShown(entry, tagsShown())
                tags[player] = entry
            end
        end
    end

    startTalkingLoop()
end

lib.onCache('game', function()
    if tagsHidden() then
        for player in pairs(tags) do
            removeTag(player)
        end
    else
        registerTags()
    end
end)

SetMpGamerTagsVisibleDistance(MAX_TAG_DISTANCE)

lib.tick.add(function()
    registerTags()
    for player in pairs(tags) do
        if not NetworkIsPlayerActive(player) then
            removeTag(player)
        end
    end
end, 5000)
