--- GTA Online job music under every running game, starting once the player is out of the
--- countdown. `music` turns it off and on, the choice is kept.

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
        TriggerMusicEvent(MUSIC.tracks[math.random(#MUSIC.tracks)])
    end
end

lib.onCache('game', update)
lib.onCache('spawned', update)

RegisterCommand('music', function()
    enabled = not enabled
    SetResourceKvp(KVP_KEY, tostring(enabled))
    lib.cache.set('music', enabled)
    hud.feed(lib.locale(enabled and 'music.enabled' or 'music.disabled'))
    update()
end, false)

RegisterKeyMapping('music', lib.locale('keybinds.music'), 'keyboard', '')

AddEventHandler('onResourceStop', function(resource)
    if resource == lib.cache.resource then
        stop()
    end
end)
