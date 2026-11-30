local ecs = lib.ecs

---@class TronLastSeenStore : EcsStore
---@field lives integer[]
---@field color integer[]

local KNOCK_OFF_DEFAULT <const> = 0

local function resetLocalPlayer()
    SetPedCanBeKnockedOffVehicle(lib.cache.ped, KNOCK_OFF_DEFAULT)
    SetTimeScale(1.0)
    lib.cache.set('outfit', nil)
end

return {
    MyRider = ecs.tag('tron.MyRider', { onRemove = resetLocalPlayer }),
    LastSeen = ecs.component('tron.LastSeen', { lives = 'integer', color = 'integer' }),
    LocalPlayer = ecs.resource('tron.LocalPlayer', {
        hasHop = { 'boolean', false },
        outfitColor = { 'integer', 0 },
        invincible = { 'boolean', false },
        sawSuddenDeath = { 'boolean', false },
        hudDirty = { 'boolean', true },
    }),

    PowerupGranted = ecs.event('tron.PowerupGranted', { { 'kind', 'string' } }),
    ZonedEffectEnded = ecs.event('tron.ZonedEffectEnded', {}),
}
