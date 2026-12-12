local Config = require('addons.prophunt.config.shared')
local client = require('addons.prophunt.client.components')
local objects = require('addons.prophunt.client.objects')

local prophunt = require('addons.prophunt.shared.components')
local audio = require('addons.prophunt.client.audio')
local ecsCore = lib.ecs.core

local PROPHUNT <const> = Config.Prophunt
local TAUNTS <const> = PROPHUNT.taunts
local CLUE_DURATION <const> = 1750
local HIT_INTERVAL <const> = 300
local PTFX_TIMEOUT <const> = 1000

---@param effect { asset: string, name: string, scale: number }
---@param position vector3
local function playEffect(effect, position)
    RequestNamedPtfxAsset(effect.asset)
    local timeout = GetGameTimer() + PTFX_TIMEOUT
    while not HasNamedPtfxAssetLoaded(effect.asset) and GetGameTimer() < timeout do Wait(0) end
    if not HasNamedPtfxAssetLoaded(effect.asset) then return end
    UseParticleFxAsset(effect.asset)
    StartParticleFxNonLoopedAtCoord(effect.name, position.x, position.y, position.z + 0.5, 0.0, 0.0, 0.0, effect.scale, false, false, false)
end

---@type EcsSystemSpec
local playTaunts = {
    name = 'PlayTaunts',
    phase = 'write',
    receives = { client.TauntHeard },
    query = { with = { client.Local } },
    writes = { client.Local },
    resources = { read = { prophunt.Round } },
    run = function(ctx)
        local heard = ctx.received(client.TauntHeard)
        if heard.count == 0 or ctx.count == 0 or not lib.cache.spawned then return end
        local round = ctx.resource(prophunt.Round)
        if round.phase ~= prophunt.Phase.seeking then return end

        local pos = GetEntityCoords(lib.cache.ped)
        local nearest, distance = nil, PROPHUNT.tauntRange
        for i = 1, heard.count do
            if heard.round[i] == round.number and TAUNTS[heard.sound[i]] then
                local dx, dy, dz = heard.x[i] - pos.x, heard.y[i] - pos.y, heard.z[i] - pos.z
                local d = math.sqrt(dx * dx + dy * dy + dz * dz)
                if d < distance then nearest, distance = i, d end
            end
        end
        if not nearest then return end

        local dx, dy = heard.x[nearest] - pos.x, heard.y[nearest] - pos.y
        local yaw = math.rad(GetGameplayCamRot(2).z)
        local right = dx * math.cos(yaw) + dy * math.sin(yaw)
        local front = dy * math.cos(yaw) - dx * math.sin(yaw)
        local pan = right / math.max(1.0, math.sqrt(dx * dx + dy * dy))
        audio.play(TAUNTS[heard.sound[nearest]].voice, pan, 0.24 - 0.20 * distance / PROPHUNT.tauntRange)

        if lib.cache.gameTeam == 'hunters' then
            local locals = ctx.view(client.Local) --[[@as ProphuntLocalStore]]
            local slot = locals.slot[ctx.entities[1]]
            local direction
            if distance < 4.0 then
                direction = 'close'
            elseif math.abs(right) > math.abs(front) then
                direction = right > 0 and 'right' or 'left'
            else
                direction = front > 0 and 'ahead' or 'behind'
            end
            locals.clue[slot] = lib.locale('prophunt.clue_' .. direction)
            locals.clueUntil[slot] = ctx.now + CLUE_DURATION
        end
    end,
}

---@type EcsSystemSpec
local showHitEffects = {
    name = 'ShowHitEffects',
    phase = 'write',
    receives = { client.PropShotSeen },
    query = { with = { client.Local } },
    writes = { client.Local },
    resources = { read = { prophunt.Round } },
    reads = { client.DisguiseObject, ecsCore.GameObject },
    run = function(ctx)
        local seen = ctx.received(client.PropShotSeen)
        if seen.count == 0 or ctx.count == 0 or ctx.resource(prophunt.Round).phase ~= prophunt.Phase.seeking then return end
        local locals = ctx.view(client.Local) --[[@as ProphuntLocalStore]]
        local slot = locals.slot[ctx.entities[1]]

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

            if seen.hunter[i] == lib.cache.serverId and ctx.now >= locals.nextHitAt[slot] then
                locals.nextHitAt[slot] = ctx.now + HIT_INTERVAL
                lib.sounds.play('select')
            end
        end
    end,
}

return { playTaunts = playTaunts, showHitEffects = showHitEffects }
