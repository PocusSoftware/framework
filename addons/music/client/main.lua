--- GTA Online adversary and Arena War music under every running game, starting once the
--- player is out of the countdown. `music` turns it off and on, the choice is kept. The song
--- is `lib.cache.musicSong`, an index into `Music.playlist` that F3 switches.

local ui = lib.ui
local ClientConfig = require('addons.music.client.config')

local MUSIC <const> = ClientConfig.Music
local PLAYLIST <const> = MUSIC.playlist
local KVP_KEY <const> = 'music_enabled'

local saved = GetResourceKvpString(KVP_KEY)
local enabled = saved == nil and MUSIC.enabled or saved == 'true'
---@type integer? the playlist index that plays right now
local playing
lib.cache.set('music', enabled)
lib.cache.set('musicSong', 1)

local function stop()
    if not playing then return end
    playing = nil
    TriggerMusicEvent(MUSIC.stopEvent)
end

--- Plays the song in `lib.cache.musicSong`, replacing the one that plays.
local function play()
    local song = lib.cache.musicSong
    if playing == song then return end

    local wasPlaying = playing ~= nil
    stop()
    playing = song
    -- The next song starts reliably only once the old one is gone.
    SetTimeout(wasPlaying and MUSIC.switchDelay or 0, function()
        if playing == song then
            TriggerMusicEvent(PLAYLIST[song].event)
        end
    end)
end

local function update()
    local game = lib.cache.game
    if not enabled or game == nil or game.state ~= 'running' then
        stop()
        return
    end

    if not lib.cache.spawned then return end

    -- Like in a job, the score replaces the car radio.
    local vehicle = GetVehiclePedIsIn(PlayerPedId(), false)
    if vehicle ~= 0 then
        SetVehicleRadioEnabled(vehicle, false)
    end

    play()
end

--- The playlist index of a music event, nil when it is not in the playlist.
---@param event string?
---@return integer?
local function songOf(event)
    for i = 1, #PLAYLIST do
        if PLAYLIST[i].event == event then return i end
    end
end

-- Every game starts with the song its mode picks with `options.music`, the player can switch
-- from there.
lib.onCache('game', function(game, previous)
    if game and previous == nil then
        lib.cache.set('musicSong', songOf(game.options?.music) or math.random(#PLAYLIST))
    end
    update()
end)
lib.onCache('spawned', update)
lib.onCache('musicSong', update)

-- Turned off and on by the key mapping below and by the settings menu.
lib.onCache('music', function(on)
    enabled = on == true
    SetResourceKvp(KVP_KEY, tostring(enabled))
    ui.feed(lib.locale(enabled and 'music.enabled' or 'music.disabled'))
    update()
end)

RegisterCommand('music', function()
    if lib.isInputBlocked() then return end
    lib.cache.set('music', not enabled)
end, false)

RegisterKeyMapping('music', lib.locale('keybinds.music'), 'keyboard', '')

-- TEMP: plays any music event to pick songs, `musictest` alone stops it.
RegisterCommand('musictest', function(_, args)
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

lib.settings.addRow({
    label = lib.locale('settings.music.label'),
    value = function() return lib.locale(lib.cache.music and 'settings.on' or 'settings.off') end,
    change = function() lib.cache.set('music', not lib.cache.music) end,
    select = function() lib.cache.set('music', not lib.cache.music) end,
})

lib.settings.addRow({
    label = lib.locale('settings.song.label'),
    value = function() return PLAYLIST[lib.cache.musicSong or 1].label end,
    change = function(step)
        lib.cache.set('musicSong', ((lib.cache.musicSong or 1) - 1 + step) % #PLAYLIST + 1)
    end,
})
