local AddEventHandler = AddEventHandler
local AddPlayerToVoiceChannel = AddPlayerToVoiceChannel
local CreateVoiceChannel = CreateVoiceChannel
local RemovePlayerFromVoiceChannel = RemovePlayerFromVoiceChannel
local SetPlayerMutedInVoiceChannel = SetPlayerMutedInVoiceChannel

local elib = _G.elib
local Config = elib.require('shared.config')

elib.voice = {}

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
function elib.voice.tuneOut(source)
    local frequency = playerFrequency[source]
    if not frequency then return end

    RemovePlayerFromVoiceChannel(radioChannels[frequency], source)
    playerFrequency[source] = nil
end

---@param source integer
---@param frequency integer
function elib.voice.tuneIn(source, frequency)
    if playerFrequency[source] == frequency then return end
    elib.voice.tuneOut(source)

    local channelId = getRadioChannel(frequency)
    AddPlayerToVoiceChannel(channelId, source)
    playerFrequency[source] = frequency

    if mutedPlayers[source] then
        SetPlayerMutedInVoiceChannel(channelId, source, true)
    end
end

---@param source integer
---@return integer?
function elib.voice.getFrequency(source)
    return playerFrequency[source]
end

---@param source integer
---@param muted boolean
function elib.voice.setMuted(source, muted)
    mutedPlayers[source] = muted or nil
    SetPlayerMutedInVoiceChannel(localChannel, source, muted)

    local frequency = playerFrequency[source]
    if frequency then
        SetPlayerMutedInVoiceChannel(radioChannels[frequency], source, muted)
    end
end

---@param source integer
---@return boolean
function elib.voice.isMuted(source)
    return mutedPlayers[source] == true
end

AddEventHandler('playerJoining', function()
    AddPlayerToVoiceChannel(localChannel, source)
end)

AddEventHandler('playerDropped', function()
    RemovePlayerFromVoiceChannel(localChannel, source)
    elib.voice.tuneOut(source)
    mutedPlayers[source] = nil
end)

elib.addCommand('radio', {
    help = elib.locale('commands.radio.help'),
    params = {
        { name = 'frequency', type = 'number', optional = true, help = elib.locale('commands.radio.frequency_help') },
    },
}, function(source, args)
    if not args.frequency then
        elib.voice.tuneOut(source)
        elib.notify(source, { description = elib.locale('voice.radio_off'), type = 'info' })
        return
    end

    elib.voice.tuneIn(source, args.frequency)
    elib.notify(source, { description = elib.locale('voice.radio_tuned', args.frequency), type = 'success' })
end)

elib.addCommand('mute', {
    help = elib.locale('commands.mute.help'),
    restricted = 'group.admin',
    params = {
        { name = 'target', type = 'playerId', help = elib.locale('commands.mute.target_help') },
    },
}, function(source, args)
    local target = args.target
    local muted = not elib.voice.isMuted(target)

    elib.voice.setMuted(target, muted)

    elib.notify(source, {
        description = elib.locale(muted and 'voice.muted_admin' or 'voice.unmuted_admin', target),
        type = 'success',
    })
    elib.notify(target, {
        description = elib.locale(muted and 'voice.muted_target' or 'voice.unmuted_target'),
        type = muted and 'error' or 'info',
    })
end)
