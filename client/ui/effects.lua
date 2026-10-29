--- GTA's own particle effects for game moments, by name: the Arena War bomb ball explosion for
--- goals, confetti for wins, the clown poof for things appearing, nitrous for boosting.

local LOAD_TIMEOUT <const> = 2000

---@class Effect
---@field asset string
---@field name string
---@field scale number

---@type table<string, Effect>
local EFFECTS <const> = {
    goal = { asset = 'scr_xs_props', name = 'scr_xs_ball_explosion', scale = 1.5 },
    confetti = { asset = 'scr_xs_celebration', name = 'scr_xs_confetti_burst', scale = 1.2 },
    appear = { asset = 'scr_rcbarry2', name = 'scr_clown_appears', scale = 1.0 },
    firework = { asset = 'scr_indep_fireworks', name = 'scr_indep_firework_starburst', scale = 1.0 },
    nitrous = { asset = 'veh_xs_vehicle_mods', name = 'veh_nitrous', scale = 1.0 },
}

--- Loads a particle asset. Must run inside a thread.
---@param asset string
---@return boolean
local function loadAsset(asset)
    if HasNamedPtfxAssetLoaded(asset) then return true end

    RequestNamedPtfxAsset(asset)
    local timeout = GetGameTimer() + LOAD_TIMEOUT
    while not HasNamedPtfxAssetLoaded(asset) and GetGameTimer() < timeout do
        Wait(0)
    end
    return HasNamedPtfxAssetLoaded(asset)
end

--- Plays a one shot effect at `coords`, only on this client. Every client plays it from the
--- same event, so nothing has to be networked.
---@param key string a key of `EFFECTS`
---@param coords vector3
---@param rgb integer[]? tint, for effects that take one
local function burst(key, coords, rgb)
    local effect = EFFECTS[key]
    if effect == nil then return end

    CreateThread(function()
        if not loadAsset(effect.asset) then return end

        UseParticleFxAsset(effect.asset)
        if rgb then
            SetParticleFxNonLoopedColour(rgb[1] / 255, rgb[2] / 255, rgb[3] / 255)
        end
        StartParticleFxNonLoopedAtCoord(effect.name, coords.x, coords.y, coords.z, 0.0, 0.0, 0.0, effect.scale, false, false, false)
    end)
end

--- Starts a looped effect on an entity that every player sees, e.g. nitrous behind the own
--- car. Must run inside a thread.
---@param key string a key of `EFFECTS`
---@param entity integer
---@param offset vector3
---@return integer? handle for `stop`
local function attach(key, entity, offset)
    local effect = EFFECTS[key]
    if effect == nil or not loadAsset(effect.asset) then return nil end

    UseParticleFxAsset(effect.asset)
    return StartNetworkedParticleFxLoopedOnEntity(effect.name, entity, offset.x, offset.y, offset.z, 0.0, 0.0, 0.0, effect.scale, false, false, false)
end

--- Starts a looped effect on a bone of an entity that every player sees, e.g. flames out of
--- an exhaust. Must run inside a thread.
---@param key string a key of `EFFECTS`
---@param entity integer
---@param boneIndex integer
---@return integer? handle for `stop`
local function attachToBone(key, entity, boneIndex)
    local effect = EFFECTS[key]
    if effect == nil or not loadAsset(effect.asset) then return nil end

    UseParticleFxAsset(effect.asset)
    return StartNetworkedParticleFxLoopedOnEntityBone(effect.name, entity, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, boneIndex, effect.scale, false, false, false)
end

---@param handle integer
local function stop(handle)
    StopParticleFxLooped(handle, false)
end

return {
    burst = burst,
    attach = attach,
    attachToBone = attachToBone,
    stop = stop,
}
