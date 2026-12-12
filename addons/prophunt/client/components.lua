local ecs = lib.ecs
local audio = require('addons.prophunt.client.audio')

---@class ProphuntLocalStore : EcsStore
---@field placed boolean[]
---@field heading number[]
---@field hasPlacedHeading boolean[]
---@field placedHeading number[]
---@field frozen boolean[]
---@field tauntSound integer[]
---@field lookedIndex integer[]
---@field lookedVariation integer[]
---@field lookedHeading number[]
---@field nextLookCheckAt integer[]
---@field syncOwn boolean[]
---@field seenRound integer[]
---@field seenHiding boolean[]
---@field seenFound boolean[]
---@field scanReadyAt integer[]
---@field scanUntil integer[]
---@field nearby boolean[]
---@field clueUntil integer[]
---@field clue string[]
---@field nextHitAt integer[]

---@class ProphuntDisguiseObjectStore : EcsStore
---@field owner integer[]
---@field model integer[]
---@field variation integer[]
---@field ped integer[]
---@field placed boolean[]
---@field heading number[]

local FreezeEntityPosition = FreezeEntityPosition
local SetEntityCollision = SetEntityCollision

---@param store ProphuntLocalStore
---@param slot integer
local function releaseLocalPlayer(store, slot)
    audio.close()
    if store.placed[slot] then
        FreezeEntityPosition(lib.cache.ped, false)
        SetEntityCollision(lib.cache.ped, true, true)
    elseif store.frozen[slot] then
        FreezeEntityPosition(lib.cache.ped, false)
    end
end

return {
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
