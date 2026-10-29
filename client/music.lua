--- GTA Online adversary and Arena War music under every running game, starting once the
--- player is out of the countdown. `music` turns it off and on, the choice is kept.

local hud = require('client.nativehud')
local ClientConfig = require('client.config')

local MUSIC <const> = ClientConfig.Music
local KVP_KEY <const> = 'music_enabled'

local saved = GetResourceKvpString(KVP_KEY)
local enabled = saved == nil and MUSIC.enabled or saved == 'true'
local playing = false
lib.cache.set('music', enabled)

local function stop()
    if not playing then return end
    playing = false
    TriggerMusicEvent(MUSIC.stopEvent)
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

    if not playing then
        playing = true
        local tracks = MUSIC.tracks[game.group] or MUSIC.tracks.default
        TriggerMusicEvent(tracks[math.random(#tracks)])
    end
end

lib.onCache('game', update)
lib.onCache('spawned', update)

-- Turned off and on by the key mapping below and by the settings menu.
lib.onCache('music', function(on)
    enabled = on == true
    SetResourceKvp(KVP_KEY, tostring(enabled))
    hud.feed(lib.locale(enabled and 'music.enabled' or 'music.disabled'))
    update()
end)

RegisterCommand('music', function()
    if lib.isInputBlocked() then return end
    lib.cache.set('music', not enabled)
end, false)

RegisterKeyMapping('music', lib.locale('keybinds.music'), 'keyboard', '')

-- TEMP: plays any music event to pick tracks, `musictest` alone stops it.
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
