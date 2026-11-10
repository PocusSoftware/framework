local AddEventHandler = AddEventHandler
local AddPlayerToVoiceChannel = AddPlayerToVoiceChannel
local CreateVoiceChannel = CreateVoiceChannel
local GetPlayers = GetPlayers
local RemovePlayerFromVoiceChannel = RemovePlayerFromVoiceChannel
local SetPlayerMutedInVoiceChannel = SetPlayerMutedInVoiceChannel

local lib = _G.lib

lib.voice = {}

local SPATIAL <const> = 1
local NON_SPATIAL <const> = 0

---@type integer?
local localChannel

---@type table<integer, integer> frequency -> channel id
local radioChannels = {}
---@type table<integer, integer> source -> frequency
local playerFrequency = {}
---@type table<integer, true> source -> muted
local mutedPlayers = {}

---@param frequency integer
---@return integer
local function getRadioChannel(frequency)
    local channelId = radioChannels[frequency]
    if not channelId then
        channelId = CreateVoiceChannel(NON_SPATIAL, 0.0)
        radioChannels[frequency] = channelId
    end
    return channelId
end

---@param options { localDistance: number }
function lib.voice.setup(options)
    assert(not localChannel, 'lib.voice.setup called twice')
    local channelId = CreateVoiceChannel(SPATIAL, options.localDistance)
    localChannel = channelId

    local players = GetPlayers()
    for i = 1, #players do
        AddPlayerToVoiceChannel(channelId, tonumber(players[i]) --[[@as integer]])
    end
end

---@param source integer
function lib.voice.tuneOut(source)
    local frequency = playerFrequency[source]
    if not frequency then return end

    RemovePlayerFromVoiceChannel(radioChannels[frequency], source)
    playerFrequency[source] = nil
end

---@param source integer
---@param frequency integer
function lib.voice.tuneIn(source, frequency)
    if playerFrequency[source] == frequency then return end
    lib.voice.tuneOut(source)

    local channelId = getRadioChannel(frequency)
    AddPlayerToVoiceChannel(channelId, source)
    playerFrequency[source] = frequency

    if mutedPlayers[source] then
        SetPlayerMutedInVoiceChannel(channelId, source, true)
    end
end

---@param source integer
---@return integer?
function lib.voice.getFrequency(source)
    return playerFrequency[source]
end

---@param source integer
---@param muted boolean
function lib.voice.setMuted(source, muted)
    mutedPlayers[source] = muted or nil
    if localChannel then
        SetPlayerMutedInVoiceChannel(localChannel, source, muted)
    end

    local frequency = playerFrequency[source]
    if frequency then
        SetPlayerMutedInVoiceChannel(radioChannels[frequency], source, muted)
    end
end

---@param source integer
---@return boolean
function lib.voice.isMuted(source)
    return mutedPlayers[source] == true
end

AddEventHandler('playerJoining', function()
    if localChannel then
        AddPlayerToVoiceChannel(localChannel, source)
    end
end)

AddEventHandler('playerDropped', function()
    if localChannel then
        RemovePlayerFromVoiceChannel(localChannel, source)
    end
    lib.voice.tuneOut(source)
    mutedPlayers[source] = nil
end)
