local ecs = lib.ecs

---@class TronLastSeenStore : EcsStore
---@field lives integer[]
---@field color integer[]

local KNOCK_OFF_DEFAULT <const> = 0

local PROTECTION_ALPHA <const> = 150
local protectedPed, protectedBike

---@param previous integer?
---@param current integer?
---@return integer?
local function updateProtection(previous, current)
    if current == 0 then current = nil end
    if previous == current then return current end
    if previous and DoesEntityExist(previous) then
        SetEntityInvincible(previous, false)
        ResetEntityAlpha(previous)
    end
    if current then
        SetEntityInvincible(current, true)
        SetEntityAlpha(current, PROTECTION_ALPHA, false)
    end
    return current
end

---@param active boolean
local function protect(active)
    protectedPed = updateProtection(protectedPed, active and lib.cache.ped or nil)
    protectedBike = updateProtection(protectedBike, active and lib.cache.vehicle or nil)
end

local function resetLocalPlayer()
    protect(false)
    SetTimeScale(1.0)

    local ped = PlayerPedId()
    if DoesEntityExist(ped) then
        SetPedCanBeKnockedOffVehicle(ped, KNOCK_OFF_DEFAULT)
        if IsPedWearingHelmet(ped) then RemovePedHelmet(ped, true) end

        local helmet = lib.cache.outfit?.props?[0]
        if helmet and GetPedPropIndex(ped, 0) >= 0 and GetPedPropCollectionName(ped, 0) == helmet.collection and GetPedPropCollectionLocalIndex(ped, 0) == helmet.drawable then
            ClearPedProp(ped, 0)
        end
    end
    lib.cache.set('outfit', nil)
end

return {
    protect = protect,
    MyRider = ecs.tag('tron.MyRider', { onRemove = resetLocalPlayer }),
    LastSeen = ecs.component('tron.LastSeen', { lives = 'integer', color = 'integer' }),
    LocalPlayer = ecs.resource('tron.LocalPlayer', {
        heldPowerup = { 'string', '' },
        zonedUntil = { 'integer', 0 },
        outfitColor = { 'integer', 0 },
        sawSuddenDeath = { 'boolean', false },
        hudDirty = { 'boolean', true },
    }),

    PowerupGranted = ecs.event('tron.PowerupGranted', { { 'kind', 'string' } }),
}
