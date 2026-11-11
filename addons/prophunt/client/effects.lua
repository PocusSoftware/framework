local Config = require('addons.prophunt.config.shared')
local objects = require('addons.prophunt.client.objects')

local PROPHUNT <const> = Config.Prophunt
local TAUNTS <const> = PROPHUNT.taunts
local AUDIO_BANK_TIMEOUT <const> = 1000

---@param sound { name: string, set: string?, bank: string?, duration: integer? }
---@param entity integer
local function playTaunt(sound, entity)
    if sound.bank then
        local timeout = GetGameTimer() + AUDIO_BANK_TIMEOUT
        while not RequestScriptAudioBank(sound.bank, false) and GetGameTimer() < timeout do Wait(0) end
    end
    if not DoesEntityExist(entity) then return end

    local soundId = sound.duration and GetSoundId() or -1
    ---@diagnostic disable-next-line: param-type-mismatch
    PlaySoundFromEntity(soundId, sound.name, entity, sound.set, false, 0)
    if soundId ~= -1 then
        Wait(sound.duration)
        StopSound(soundId)
        ReleaseSoundId(soundId)
    end
end

lib.onClient(lib.CLIENT_EVENT.PROPHUNT_TAUNTED, function(payload)
    local sound = TAUNTS[payload.sound]
    local player = GetPlayerFromServerId(payload.player)
    if sound == nil or player == -1 then return end

    local object = objects.byPlayer[payload.player]
    local entity = object and DoesEntityExist(object.entity) and object.entity or GetPlayerPed(player)
    if #(GetEntityCoords(entity) - GetEntityCoords(lib.cache.ped)) > PROPHUNT.tauntRange then return end

    if sound.bank or sound.duration then
        CreateThread(function()
            playTaunt(sound, entity)
        end)
    else
        playTaunt(sound, entity)
    end
end)

lib.onClient(lib.CLIENT_EVENT.PROPHUNT_HIT, function(payload)
    local object = objects.byPlayer[payload.target]
    local player = GetPlayerFromServerId(payload.target)
    local ped = player ~= -1 and GetPlayerPed(player) or 0
    local entity = object and DoesEntityExist(object.entity) and object.entity or ped
    if entity ~= 0 then
        local position = GetEntityCoords(entity)
        for _, effect in ipairs(PROPHUNT.hitEffects) do
            CreateThread(function()
                RequestNamedPtfxAsset(effect.asset)
                local timeout = GetGameTimer() + 1000
                while not HasNamedPtfxAssetLoaded(effect.asset) and GetGameTimer() < timeout do Wait(0) end
                UseParticleFxAsset(effect.asset)
                StartParticleFxNonLoopedAtCoord(effect.name, position.x, position.y, position.z + 0.5, 0.0, 0.0, 0.0, effect.scale, false, false, false)
            end)
        end
    end

    if payload.hunter == lib.cache.serverId then
        local sound = PROPHUNT.hitSound
        PlaySoundFrontend(-1, sound.name, sound.set, true)
    end
end)
