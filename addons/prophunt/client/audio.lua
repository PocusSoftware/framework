local PROPHUNT <const> = require('addons.prophunt.config.shared').Prophunt
local RANGE <const> = math.ceil(PROPHUNT.tauntRange)
local BANK <const> = 'dlc_pocusph/taunts'
local SOUND_SET <const> = 'DLC_POCUSPH_SET'
local audio = {}
local previewId = -1
local loaded = false
---@type TickTask?
local loading

local function ready()
    if not loaded then loaded = RequestScriptAudioBank(BANK, false) end
    return loaded
end

function audio.open()
    if ready() or loading then return end
    local timeout = GetGameTimer() + 3000
    loading = lib.tick.add(function(now)
        if ready() or now >= timeout then return false end
    end, 50, function()
        loading = nil
    end)
end

function audio.stopPreview()
    if previewId == -1 then return end
    StopSound(previewId)
    ReleaseSoundId(previewId)
    previewId = -1
end

function audio.close()
    audio.stopPreview()
    if loading then loading:stop() end
    ReleaseNamedScriptAudioBank(BANK)
    loaded = false
end

function audio.preview(index)
    if not ready() then return end
    audio.stopPreview()
    local sound = PROPHUNT.taunts[index]
    previewId = GetSoundId()
    if previewId == -1 then return end
    PlaySoundFrontend(previewId, 'preview_' .. sound.voice, SOUND_SET, true)
end

function audio.play(index, x, y, z)
    if not ready() then return end
    local sound = PROPHUNT.taunts[index]
    PlaySoundFromCoord(-1, sound.voice, x, y, z, SOUND_SET, false, RANGE, false)
end

return audio
