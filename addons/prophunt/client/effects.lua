local Config = require('addons.prophunt.config.shared')
local client = require('addons.prophunt.client.components')
local objects = require('addons.prophunt.client.objects')

local ecsCore = lib.ecs.core

local PROPHUNT <const> = Config.Prophunt
local TAUNTS <const> = PROPHUNT.taunts
local AUDIO_BANK_TIMEOUT <const> = 1000
local PTFX_TIMEOUT <const> = 1000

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

---@param effect { asset: string, name: string, scale: number }
---@param position vector3
local function playEffect(effect, position)
    RequestNamedPtfxAsset(effect.asset)
    local timeout = GetGameTimer() + PTFX_TIMEOUT
    while not HasNamedPtfxAssetLoaded(effect.asset) and GetGameTimer() < timeout do Wait(0) end
    UseParticleFxAsset(effect.asset)
    StartParticleFxNonLoopedAtCoord(effect.name, position.x, position.y, position.z + 0.5, 0.0, 0.0, 0.0, effect.scale, false, false, false)
end

---@type EcsSystemSpec
local playTaunts = {
    name = 'PlayTaunts',
    phase = 'write',
    receives = { client.TauntHeard },
    reads = { client.DisguiseObject, ecsCore.GameObject },
    run = function(ctx)
        local heard = ctx.received(client.TauntHeard)
        if heard.count == 0 then return end

        local store = ctx.view(client.DisguiseObject) --[[@as ProphuntDisguiseObjectStore]]
        local gameObjects = ctx.view(ecsCore.GameObject)
        for i = 1, heard.count do
            local sound = TAUNTS[heard.sound[i]]
            local player = GetPlayerFromServerId(heard.player[i])
            if sound and player ~= -1 then
                local handle = objects.handleOf(store, gameObjects, heard.player[i])
                local entity = handle and DoesEntityExist(handle) and handle or GetPlayerPed(player)
                if #(GetEntityCoords(entity) - GetEntityCoords(lib.cache.ped)) <= PROPHUNT.tauntRange then
                    if sound.bank or sound.duration then
                        CreateThread(function()
                            playTaunt(sound, entity)
                        end)
                    else
                        playTaunt(sound, entity)
                    end
                end
            end
        end
    end,
}

---@type EcsSystemSpec
local showHitEffects = {
    name = 'ShowHitEffects',
    phase = 'write',
    receives = { client.PropShotSeen },
    reads = { client.DisguiseObject, ecsCore.GameObject },
    run = function(ctx)
        local seen = ctx.received(client.PropShotSeen)
        if seen.count == 0 then return end

        local store = ctx.view(client.DisguiseObject) --[[@as ProphuntDisguiseObjectStore]]
        local gameObjects = ctx.view(ecsCore.GameObject)
        for i = 1, seen.count do
            local target = seen.target[i]
            local player = GetPlayerFromServerId(target)
            local ped = player ~= -1 and GetPlayerPed(player) or 0
            local handle = objects.handleOf(store, gameObjects, target)
            local entity = handle and DoesEntityExist(handle) and handle or ped
            if entity ~= 0 then
                local position = GetEntityCoords(entity)
                for _, effect in ipairs(PROPHUNT.hitEffects) do
                    CreateThread(function()
                        playEffect(effect, position)
                    end)
                end
            end

            if seen.hunter[i] == lib.cache.serverId then
                local sound = PROPHUNT.hitSound
                PlaySoundFrontend(-1, sound.name, sound.set, true)
            end
        end
    end,
}

return { playTaunts = playTaunts, showHitEffects = showHitEffects }
