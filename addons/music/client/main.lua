---@class GameModeOptions
---@field music boolean? Allow music (default true).
---@field musicEvent string? Initial playlist event. A random track is used when omitted.

local ui = lib.ui
local ClientConfig = require('addons.music.config.client')

local MUSIC <const> = ClientConfig.Music
local PLAYLIST <const> = MUSIC.playlist
local KVP_KEY <const> = 'music_enabled'

local saved = GetResourceKvpString(KVP_KEY)
local enabled = saved == nil and MUSIC.enabled or saved == 'true'
---@type integer?
local playing
lib.cache.set('music', enabled)
lib.cache.set('musicSong', 1)

local function stop()
    if not playing then return end
    playing = nil
    TriggerMusicEvent(MUSIC.stopEvent)
end

local function play()
    local song = lib.cache.musicSong
    if playing == song then return end

    local wasPlaying = playing ~= nil
    stop()
    playing = song
    SetTimeout(wasPlaying and MUSIC.switchDelay or 0, function()
        if playing == song then
            TriggerMusicEvent(PLAYLIST[song].event)
        end
    end)
end

local function musicAllowed()
    return core.gamemode.isFeatureAllowed('music')
end

local function update()
    local game = lib.cache.game
    if not enabled or game == nil or game.state ~= 'running' or not musicAllowed() then
        stop()
        return
    end

    if not lib.cache.spawned then return end

    local vehicle = lib.cache.vehicle
    if vehicle then
        SetVehicleRadioEnabled(vehicle, false)
    end

    play()
end

---@param event string?
---@return integer?
local function songOf(event)
    for i = 1, #PLAYLIST do
        if PLAYLIST[i].event == event then return i end
    end
end

lib.onCache('game', function(game, previous)
    if game and previous == nil and musicAllowed() then
        lib.cache.set('musicSong', songOf(game.options?.musicEvent) or math.random(#PLAYLIST))
    end
    update()
end)
lib.onCache('spawned', update)
lib.onCache('musicSong', update)

lib.onCache('music', function(on)
    enabled = on == true
    SetResourceKvp(KVP_KEY, tostring(enabled))
    ui.feed(lib.locale(enabled and 'music.enabled' or 'music.disabled'))
    update()
end)

RegisterCommand('music', function()
    if not musicAllowed() or lib.isInputBlocked() then return end
    lib.cache.set('music', not enabled)
end, false)

RegisterKeyMapping('music', lib.locale('keybinds.music'), 'keyboard', '')

RegisterCommand('musictest', function(_, args)
    if not musicAllowed() then return end
    TriggerMusicEvent(MUSIC.stopEvent)
    if args[1] then
        print(('musictest: %s %s'):format(args[1], TriggerMusicEvent(args[1]) and 'started' or 'failed'))
    end
end, false)

AddEventHandler('onResourceStop', function(resource)
    if resource == lib.cache.resource then
        stop()
    end
end)

---@type string[]
local SONG_LABELS <const> = {}
for i = 1, #PLAYLIST do
    SONG_LABELS[i] = PLAYLIST[i].label
end

core.settings.define('music', {
    label = lib.locale('settings.music.label'),
    kind = 'toggle',
    get = function() return lib.cache.music == true end,
    set = function(on) lib.cache.set('music', on == true) end,
})

core.settings.define('musicSong', {
    feature = 'music',
    label = lib.locale('settings.song.label'),
    kind = 'choice',
    choices = SONG_LABELS,
    get = function() return lib.cache.musicSong or 1 end,
    set = function(index) lib.cache.set('musicSong', index) end,
})
