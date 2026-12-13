local ecs = lib.ecs
local audio = require('addons.prophunt.client.audio')

local FreezeEntityPosition = FreezeEntityPosition
local SetEntityCollision = SetEntityCollision

---@type integer?
local hiddenPed

---@param ped integer?
local function hidePed(ped)
    if hiddenPed and hiddenPed ~= ped then
        if DoesEntityExist(hiddenPed) and (hiddenPed ~= lib.cache.ped or lib.cache.spawned) then
            SetEntityVisible(hiddenPed, true, false)
        end
        hiddenPed = nil
    end
    if ped and IsEntityVisible(ped) then
        SetEntityVisible(ped, false, false)
        hiddenPed = ped
    end
end

---@param store prophunt.Local
---@param slot integer
local function releaseLocalPlayer(store, slot)
    hidePed(nil)
    audio.close()
    if store.placed[slot] then
        FreezeEntityPosition(lib.cache.ped, false)
        SetEntityCollision(lib.cache.ped, true, true)
    elseif store.frozen[slot] then
        FreezeEntityPosition(lib.cache.ped, false)
    end
end

return {
    hidePed = hidePed,
    Local = ecs.component('prophunt.Local', {
        placed = { 'boolean', false },
        heading = { 'number', 0.0 },
        hasPlacedHeading = { 'boolean', false },
        placedHeading = { 'number', 0.0 },
        frozen = { 'boolean', false },
        tauntSound = { 'integer', 1 },
        lookedIndex = { 'integer', 0 },
        lookedVariation = { 'integer', 0 },
        lookedHeading = { 'number', 0.0 },
        nextLookCheckAt = { 'integer', 0 },
        syncOwn = { 'boolean', false },
        seenRound = { 'integer', 0 },
        seenHiding = { 'boolean', false },
        seenFound = { 'boolean', false },
        scanReadyAt = { 'integer', 0 },
        scanUntil = { 'integer', 0 },
        nearby = { 'boolean', false },
        clueUntil = { 'integer', 0 },
        clue = { 'string', '' },
        nextHitAt = { 'integer', 0 },
    }, { onRemove = releaseLocalPlayer }),
    DisguiseObject = ecs.component('prophunt.DisguiseObject', {
        owner = 'integer',
        model = 'integer',
        variation = 'integer',
        ped = 'integer',
        placed = 'boolean',
        heading = 'number',
    }),
    DecoyObject = ecs.component('prophunt.DecoyObject', { expiresAt = 'integer' }),
    Outside = ecs.tag('prophunt.Outside'),

    TauntHeard = ecs.event('prophunt.TauntHeard', { { 'round', 'integer' }, { 'sound', 'integer' }, { 'x', 'number' }, { 'y', 'number' }, { 'z', 'number' } }),
    PropShotSeen = ecs.event('prophunt.PropShotSeen', { { 'target', 'integer' }, { 'hunter', 'integer' } }),
    SpawnedChanged = ecs.event('prophunt.SpawnedChanged', { { 'spawned', 'boolean' } }),
}
