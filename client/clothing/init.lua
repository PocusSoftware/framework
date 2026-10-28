---@param model number
---@return boolean
local function isFreemodeModel(model)
    return model == `mp_m_freemode_01` or model == `mp_f_freemode_01`
end

---@param timeoutMs number|nil
---@return boolean
local function awaitFreemodePed(timeoutMs)
    local timeout = GetGameTimer() + (timeoutMs or 5000)
    while GetGameTimer() < timeout do
        local ped = PlayerPedId()
        if ped ~= 0 and DoesEntityExist(ped) and isFreemodeModel(GetEntityModel(ped)) then
            return true
        end
        Wait(50)
    end

    return false
end

---@param raw unknown
---@return PlayerAppearance
local function normalizeAppearance(raw)
    return Clothing.NormalizeAppearance(raw, lib.cache.ped)
end

---@param appearance PlayerAppearance
local function applyAppearance(appearance)
    local playerPed = lib.cache.ped
    Clothing.ApplyAppearance(appearance, playerPed)
end

---@param waitForFreemode boolean|nil
local function requestAndApplyAppearance(waitForFreemode)
    if waitForFreemode then
        awaitFreemodePed(5000)
    end

    local rawAppearance = lib.callback.await(lib.CALLBACK.GET_APPEARANCE)
    local appearance = normalizeAppearance(rawAppearance)
    applyAppearance(appearance)
end

--- A gamemode outfit set through `lib.cache.set('outfit', ...)`, worn over the saved appearance.
---@param outfit GameOutfit
local function applyOutfit(outfit)
    local playerPed = lib.cache.ped

    for componentId, variation in pairs(outfit.components or {}) do
        Clothing.ApplyComponent(playerPed, componentId, variation)
    end

    for propId, variation in pairs(outfit.props or {}) do
        Clothing.ApplyProp(playerPed, propId, variation)
    end
end

lib.onCache('spawned', function(spawned)
    if not spawned then return end
    requestAndApplyAppearance(true)

    local outfit = lib.cache.outfit
    if outfit then
        applyOutfit(outfit)
    end
end)

lib.onCache('outfit', function(outfit)
    if outfit then
        applyOutfit(outfit)
    else
        requestAndApplyAppearance(false)
    end
end)

-- TEMP: the skin menu has no UI right now, these try clothes on by id so outfits can be built
-- for `outfitdump`. Nothing is saved, respawning restores the saved appearance.
-- cloth <component> [drawable] [texture], without a drawable it prints how many there are.

---@param value string?
---@return integer?
local function toInteger(value)
    return math.tointeger(tonumber(value))
end

RegisterCommand('cloth', function(_, args)
    local playerPed = lib.cache.ped
    local componentId, drawable, texture = toInteger(args[1]), toInteger(args[2]), toInteger(args[3]) or 0
    if not componentId then
        print('usage: cloth <component> [drawable] [texture]')
        return
    end

    if not drawable then
        print(('component %d has %d drawables'):format(componentId, Clothing.GetDrawableCount(componentId, playerPed)))
        return
    end

    Clothing.ApplyComponent(playerPed, componentId, Clothing.GetComponentFromGlobal(componentId, drawable, texture, 0, playerPed))
    print(('component %d: drawable %d, texture %d of %d'):format(componentId, drawable, texture, Clothing.GetTextureCount(componentId, drawable, playerPed)))
end, false)

-- TEMP: see cloth. prop <prop> [drawable] [texture], drawable -1 removes it.
RegisterCommand('prop', function(_, args)
    local playerPed = lib.cache.ped
    local propId, drawable, texture = toInteger(args[1]), toInteger(args[2]), toInteger(args[3]) or 0
    if not propId then
        print('usage: prop <prop> [drawable] [texture]')
        return
    end

    if not drawable then
        print(('prop %d has %d drawables'):format(propId, Clothing.GetPropDrawableCount(propId, playerPed)))
        return
    end

    Clothing.ApplyProp(playerPed, propId, Clothing.GetPropFromGlobal(propId, drawable, texture, playerPed))
    print(('prop %d: drawable %d, texture %d of %d'):format(propId, drawable, texture, Clothing.GetPropTextureCount(propId, drawable, playerPed)))
end, false)

-- Prints the current clothes as a `GameOutfit` table, to copy into a gamemode's config.
RegisterCommand('outfitdump', function()
    local playerPed = lib.cache.ped
    local lines = { '{', '    components = {' }

    for _, componentId in pairs(Clothing.BodyComponents) do
        local v = Clothing.GetCurrentComponent(componentId, playerPed)
        lines[#lines + 1] = ("        [%d] = { collection = '%s', drawable = %d, texture = %d },"):format(componentId, v.collection, v.drawable, v.texture)
    end

    lines[#lines + 1] = '    },'
    lines[#lines + 1] = '    props = {'

    for _, propId in pairs(Clothing.PropSlots) do
        local v = Clothing.GetCurrentProp(propId, playerPed)
        lines[#lines + 1] = ("        [%d] = { collection = '%s', drawable = %d, texture = %d },"):format(propId, v.collection, v.drawable, v.texture)
    end

    lines[#lines + 1] = '    },'
    lines[#lines + 1] = '}'
    print(table.concat(lines, '\n'))
end, false)
