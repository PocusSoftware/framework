local AddEventHandler = AddEventHandler
local AddPlayerToVoiceChannel = AddPlayerToVoiceChannel
local CreateVoiceChannel = CreateVoiceChannel
local RemovePlayerFromVoiceChannel = RemovePlayerFromVoiceChannel
local SetPlayerMutedInVoiceChannel = SetPlayerMutedInVoiceChannel

local lib = _G.lib
local Config = lib.require('shared.config')

lib.voice = {}

local SPATIAL <const> = 1
local NON_SPATIAL <const> = 0

local localChannel = CreateVoiceChannel(SPATIAL, Config.Voice.localDistance)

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
    SetPlayerMutedInVoiceChannel(localChannel, source, muted)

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
    AddPlayerToVoiceChannel(localChannel, source)
end)

AddEventHandler('playerDropped', function()
    RemovePlayerFromVoiceChannel(localChannel, source)
    lib.voice.tuneOut(source)
    mutedPlayers[source] = nil
end)

lib.addCommand('radio', {
    help = lib.locale('commands.radio.help'),
    params = {
        { name = 'frequency', type = 'number', optional = true, help = lib.locale('commands.radio.frequency_help') },
    },
}, function(source, args)
    if not args.frequency then
        lib.voice.tuneOut(source)
        lib.notify(source, { description = lib.locale('voice.radio_off'), type = 'info' })
        return
    end

    lib.voice.tuneIn(source, args.frequency)
    lib.notify(source, { description = lib.locale('voice.radio_tuned', args.frequency), type = 'success' })
end)

lib.addCommand('mute', {
    help = lib.locale('commands.mute.help'),
    restricted = 'group.admin',
    params = {
        { name = 'target', type = 'playerId', help = lib.locale('commands.mute.target_help') },
    },
}, function(source, args)
    local target = args.target
    local muted = not lib.voice.isMuted(target)

    lib.voice.setMuted(target, muted)

    lib.notify(source, {
        description = lib.locale(muted and 'voice.muted_admin' or 'voice.unmuted_admin', target),
        type = 'success',
    })
    lib.notify(target, {
        description = lib.locale(muted and 'voice.muted_target' or 'voice.unmuted_target'),
        type = muted and 'error' or 'info',
    })
end)
